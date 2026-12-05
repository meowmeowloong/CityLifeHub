# CityLifeHub · 城市生活平台

基于黑马点评（`com.hmdp`）的 Java 后端学习项目。当前版本提供商铺查询、探店笔记、优惠券秒杀和订单超时检查。可从一次商铺查询入门，再沿着订单号追踪 Redis、RocketMQ 和 MySQL 的交接过程。

## 技术栈

Java 8 源码级别，Spring Boot 2.3.12、MyBatis-Plus 3.4.3、MySQL、Redis、Lua、Redisson 和 RocketMQ。运行准备使用 Java 开发工具包（JDK）17、Maven 3.9、MySQL 8、Redis 7 和 RocketMQ 4.9。

## 本地启动

1. 启动本地 Redis，以及 RocketMQ 的 NameServer 和 Broker。默认地址分别是 `127.0.0.1:6379` 和 `127.0.0.1:9876`。首次搭建 RocketMQ 可参照 [Apache RocketMQ 4.x 快速开始](https://rocketmq.apache.org/docs/4.x/quickstart/01quickstart/)。Broker 须允许本地创建或预先创建 `seckill-order-topic`、`order-timeout-topic` 和 `cache-delete-topic`。
2. 在 MySQL 新建一个空的 `dingping` 库，导入 [初始化脚本](src/main/resources/db/hmdp.sql)。脚本会重建同名业务表，请在空库执行。Git Bash 示例如下。

   ```bash
   mysql -u root -p -e 'CREATE DATABASE dingping CHARACTER SET utf8mb4;'
   mysql -u root -p --default-character-set=utf8mb4 dingping < src/main/resources/db/hmdp.sql
   ```

3. 从仓库根目录打包并启动。在密码提示里输入 MySQL 密码。数据库账号和地址不同可设置 `CITYHUB_DB_USER`、`CITYHUB_DB_URL`。Redis 和 RocketMQ 地址可通过 `SPRING_REDIS_HOST`、`SPRING_REDIS_PORT`、`ROCKETMQ_NAME_SERVER` 配置。

   ```bash
   mvn -DskipTests package
   read -rsp 'MySQL password: ' CITYHUB_DB_PASSWORD
   printf '\n'
   export CITYHUB_DB_PASSWORD
   java -jar target/hm-dianping-0.0.1-SNAPSHOT.jar
   ```

4. 在另一个终端发送只读请求。商铺类型列表与按类型查询均应返回 `success: true` 和非空的 `data`。

   ```bash
   curl -fsS 'http://127.0.0.1:8081/shop-type/list'
   curl -fsS 'http://127.0.0.1:8081/shop/of/type?typeId=1'
   ```

## 从源码哪里开始

- **商铺查询**由 [ShopController](src/main/java/com/hmdp/controller/ShopController.java#L73) 接收参数，[ShopServiceImpl](src/main/java/com/hmdp/service/impl/ShopServiceImpl.java#L257) 按查询条件读取 MySQL 或使用 Redis 地理索引。
- **优惠券秒杀**由 [VoucherOrderServiceImpl](src/main/java/com/hmdp/service/impl/VoucherOrderServiceImpl.java#L201) 执行 Lua，在 Redis 预扣库存并记录抢购用户。脚本也会写入 Redis Stream。当前请求方法直接将订单消息交给 RocketMQ，然后返回订单号，Stream 的消费逻辑保留在注释中。
- **建单与关单**由 [落单消费者](src/main/java/com/hmdp/listener/SeckillVoucherListener.java#L35) 写入 MySQL、扣减数据库库存并发送延迟检查消息。[关单消费者](src/main/java/com/hmdp/listener/OrderTimeoutListener.java#L24) 收到消息后检查受理的订单是否仍待支付。

## 实验路线

从 [Lab 入口](labs/README.md) 选一个可复现的场景。先用请求、断点和数据库查询观察现有行为，再练习 Redis 预占、消息交接、事务落单和支付与关单竞争。每项优化以实验验收结果为准。

## 来源和许可

项目底座来自黑马点评课程，继承代码保留原有署名和 [MIT 许可](LICENSE)。课程之后的实验路线参考 [小熊饼干《手把手教你魔改黑马点评·项目篇》](https://www.xiaohongshu.com/explore/6b0297b7000000001603e04e)。初始化脚本内的账户数据为演示记录。
