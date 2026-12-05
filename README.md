# CityLifeHub · 城市生活平台

CityLifeHub 是基于黑马点评的本地生活服务后端，提供商铺查询、探店笔记、关注动态、优惠券秒杀和订单管理接口。

## 主要功能

- **商铺查询** 支持按分类分页和按地理位置查找附近商铺，使用 Redis 缓存商铺数据。
- **探店互动** 支持发布笔记、点赞、关注和浏览关注动态。
- **优惠券秒杀** 使用 Redis 和 Lua 校验库存及重复领取，通过 RocketMQ 异步创建订单，并定时检查待支付订单。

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

## 许可

项目基于黑马点评，保留原有署名，采用 [MIT 许可](LICENSE)。
