# CityLifeHub 秒杀与订单 Lab

先用 [基础实验](基础实验.md) 跟一遍 Spring 请求、MySQL 查询、Redis 命令和限流。再从下面的 Lua 预占开始，接上 [进阶实验](进阶实验.md) 中的消息交接、落单、补偿、关单和缓存回填。每轮由学习者实现核心逻辑，完成后再验收，用提交记录区分教程代码、个人实现和工具辅助。

1. **Lab 1：Redis 预占。** 核对库存和一人一单，记录谁占用了哪个订单号，再写入 Stream。今天只写这一段。
2. **Lab 2：消息交接与幂等落单。** 从 Stream 读取，确认 MySQL 事务提交后再确认消息。结合 RocketMQ 梳理重复交付和重试，观察同一订单重复到达时库存只扣一次。
3. **Lab 3：失败释放与到期关单。** 验证旧订单的补偿是否会碰到新订单的预占，再用支付与关单的状态竞争检查库存回补。

## Lab 1：一张券，两次请求

先看现有 [seckill.lua](../src/main/resources/seckill.lua#L16-L37)。它已经扣库存、记录用户和写 Stream。目前 [Java 入口](../src/main/java/com/hmdp/service/impl/VoucherOrderServiceImpl.java#L200-L239) 又直接发 RocketMQ。这个实验只研究 Lua 入口，把预占记录从「用户抢过」推进到「用户占用的是哪张订单」，给后续补偿留下核对依据。

你要改的是 [reserve.lua](01-seckill-reservation/reserve.lua)，按顺序手写四处 TODO。相同用户重复请求返回 `2`，即使库存已经用完也优先识别重复；其他用户遇到库存用完返回 `1`。只有成功请求返回 `0`、扣减库存并追加事件。先用库存初值 `1` 把行为跑明白。

在 `projects/CityHub` 下用 Git Bash 运行下面的命令。它启动一次性 Redis 容器，不映射端口。原有项目 Redis 的数据不会被使用。

```bash
docker run --rm -i redis:7-alpine sh -ec '
  redis-server --save "" --appendonly no --daemonize yes
  redis-cli -e SET lab:stock 1 >/dev/null
  script=$(redis-cli -e -x SCRIPT LOAD)
  redis-cli -e EVALSHA "$script" 3 lab:stock lab:reserved lab:orders 7 42 101
  redis-cli -e EVALSHA "$script" 3 lab:stock lab:reserved lab:orders 7 42 102
  redis-cli -e EVALSHA "$script" 3 lab:stock lab:reserved lab:orders 8 42 103
  redis-cli -e GET lab:stock
  redis-cli -e HGET lab:reserved 7
  redis-cli -e XLEN lab:orders
' < labs/01-seckill-reservation/reserve.lua
```

写完后，六行依次应为 `0`、`2`、`1`、`0`、`101`、`1`，分别表示预占成功、重复请求、库存不足、库存余量、原订单号、事件数量。助手将在你写完后补并发和失败路径测试。

**边写边想。** 同一个用户的第二次请求带来新订单号 `102`，为什么要保留 `101`？如果把 `XADD` 那一行删掉，项目还能跑吗？从用户收到返回值开始，沿着库存、预占和 Stream 说清会停在哪一步。

## Lab 2 子实验：建单和扣库存一起提交

从 [SeckillVoucherListener.onMessage](../src/main/java/com/hmdp/listener/SeckillVoucherListener.java#L35-L47) 开始。监听器先保存订单，再按 `stock > 0` 扣减 MySQL 库存。当前两步没有共用一个事务，监听器也没有检查扣减结果。如果库存更新影响 0 行，订单仍可能已经保存。

**待本人实现。** 让监听器调用由 Spring 管理的事务方法，把订单写入和 MySQL 库存扣减放到同一个事务里。检查扣减结果，影响 0 行时回滚订单写入。用同一个订单号复验已经提交的订单再次到达时的行为。

- 初始库存为 `1`，处理订单 `101` 后，应有一条 `101` 订单，库存变成 `0`。
- 初始库存为 `0`，处理订单 `102` 后，应查不到 `102` 订单，库存保持 `0`。
- 把已提交的 `101` 再投递一次，应仍只有一条 `101` 订单，库存保持 `0`。
