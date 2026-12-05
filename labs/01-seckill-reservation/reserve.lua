-- KEYS[1]：券的库存键，String，整数。
-- KEYS[2]：券的预占键，Hash，字段为用户 ID，值为订单 ID。
-- KEYS[3]：待落单事件流，Stream。
-- ARGV[1..3]：用户 ID、优惠券 ID、订单 ID，均为字符串。
local stockKey = KEYS[1]
local reservationKey = KEYS[2]
local streamKey = KEYS[3]
local userId = ARGV[1]
local voucherId = ARGV[2]
local orderId = ARGV[3]

-- TODO 1：检查该用户是否已经预占。已预占返回 2，保留原订单号。
-- TODO 2：检查券的库存。库存缺失或不足返回 1。
-- TODO 3：扣减库存、记录用户与订单的对应关系、追加流事件。
--         事件字段使用 userId、voucherId、id，与原项目接收的数据一致。
-- TODO 4：成功时返回 0。
return redis.error_reply('TODO: implement reservation')
