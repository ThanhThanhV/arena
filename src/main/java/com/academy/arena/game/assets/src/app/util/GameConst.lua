local GameConst = {

ATTR_HP     					=2,
ATTR_PHY_ATTACK     			=5,
ATTR_PHY_DEF     				=6,
ATTR_SPE_ATTACK     			=7,
ATTR_SPE_DEF     				=8,
ATTR_SPEED     				=9,
ATTR_CRIT_PARM     			=102,
ATTR_TENACITY_PARM     		=103,
ATTR_DODGE_PARM     			=104,
ATTR_HIT_PARM     			=105,
ATTR_CRIT_DAMAGE_PARM     	=106,
ATTR_CRITED_DAMAGE_PARM     	=107,
ATTR_EFFECT_HIT_PARM     		=108,
ATTR_EFFECT_HITED_PARM     	=109,
ATTR_DAMAGE_ADD_PARM     		=110,
ATTR_DAMAGE_SUB_PARM     		=111,
ATTR_EFFECT_TREAT     		=112,
ATTR_EFFECT_TREATED     		=114,
ATTR_NORMAL_DAMAGE_ADD     	=116,
ATTR_FIRE_DAMAGE_ADD     		=117,
ATTR_WATER_DAMAGE_ADD     	=118,
ATTR_GRASS_DAMAGE_ADD     	=119,
ATTR_THUNDER_DAMAGE_ADD     	=120,
ATTR_ICE_DAMAGE_ADD     		=121,
ATTR_WRESTLE_DAMAGE_ADD     	=122,
ATTR_POISON_DAMAGE_ADD     	=123,
ATTR_FLOOR_DAMAGE_ADD     	=124,
ATTR_FLY_DAMAGE_ADD     		=125,
ATTR_SUPERPOWER_DAMAGE_ADD    =126,
ATTR_WORM_DAMAGE_ADD     		=127,
ATTR_STONE_DAMAGE_ADD     	=128,
ATTR_GHOST_DAMAGE_ADD     	=129,
ATTR_DRAGON_DAMAGE_ADD     	=130,
ATTR_EVIL_DAMAGE_ADD     		=131,
ATTR_STEEL_DAMAGE_ADD     	=132,
ATTR_FAIRY_DAMAGE_ADD     	=133,

IT_MATERIAL = 1,	--材料
IT_MATERIAL_START = 1000,
IT_MATERIAL_BREAK = 1001,
IT_MATERIAL_ADVANCE = 1002,
IT_MATERIAL_SKILL = 1003,--技能重置材料
IT_MATERIAL_SKILLPOINT_BOOK = 1004,--使用得到招式点
IT_MATERIAL_EVOLUTION = 1005,--进化材料
IT_MATERIAL_UNIVERSAL = 1006,--万能材料


IT_COST = 2,		--消耗品
IT_COST_START = 2000,
IT_COST_SKILL = 2001,--技能点

IT_GIFT = 3,		--礼包

IT_EQUIPMENT_START = 4000,
IT_WEAPON	= 4001, --武器
IT_ARMOR	= 4002, --防具
IT_ORNAMENT	= 4003, --饰品

IT_HERO = 5, --精灵
IT_HERO_ITEM = 5001,

IT_FRAGMENT_START = 6000,
IT_HERO_FRAGMENT = 6001,		 --精灵碎片
IT_UNIVERSAL_HERO = 6002,	 --万能精灵碎片 
IT_EQUIPMENT_FRAGMENT = 6003, --装备碎片
IT_UNIVERSAL_EQUIPMENT = 6004,--万能装备碎片
IT_RUNE_FRAGMENT = 6005,		 --符文碎片
IT_UNIVERSAL_RUNE = 6006,	 --万能符文碎片

IT_RUNE = 7,				--符文
IT_RUNE_START = 7000,
IT_RUNE_A = 7001,
IT_RUNE_B = 7002,
IT_RUNE_C = 7003,
IT_RUNE_D = 7004,
IT_RUNE_E = 7005,
IT_RUNE_F = 7006,

IT_CONST = 8,
IT_CONST_START = 8000,
IT_GOLD = 1,		--金币
IT_DIAMOND = 8002,	--钻石
IT_RISK = 8003,		--冒险值
IT_PLAYER_EXP = 8004,--玩家经验
IT_HERO_EXP = 8005,	--精灵经验
IT_CATCH_SCORE = 8006,--捕捉积分
IT_GUILD_MONEY = 8007,--联盟货币
IT_GUILD_EXP = 8008,--联盟经验
IT_ARENA_MONEY = 8009,--竞技场货币
-- IT_ARENA_SCORE = 8010,--徽章
--  8011,--荣誉

IT_SKILL = 9,		--技能书
IT_SKILL_START	= 9000,
IT_SKILL_A = 9001,

IT_SWEET = 10,	--糖果
IT_SWEET_START = 10000,
IT_SWEET_CANDY = 10001,
IT_SWEET_LOLLY = 10002,
IT_SWEET_PUDDING = 10003,
IT_SWEET_DOUGHNUT = 10004,

IT_SKILL_COMMON_GETAWAY = 9900,
--------------------------------------------------
SHOPTYPE = {
	NORMAL_SHOP_TYPE,		-- 普通商店
	ARENA_SHOP_TYPE	,	-- 竞技商店
	HONOR_SHOP_TYPE	,	-- 荣誉商店
	BADGE_SHOP_TYPE	,	-- 徽章商店
	UNION_SHOP_TYPE	,	-- 联盟商店
	GASHAPON_SHOP_TYPE,	-- 扭蛋商店
},

--BUFF类型
BUFFER = {
	TYPE_108  = 108 --变身效果
},

--Effect类型
EFFECT = {
	TYPE_96  = 96, --复活效果
	TYPE_2   = 2, --恢复效果
},

GameLineTypeCK = {
	1,  ----主线战斗
	6,  --竞技场防守
	7,  --冠军赛防守阵容
	9,  --天梯赛防守
	11,  --跨服冠军赛防守,
	15,
	17,
	19, -- 至尊段位赛
	20, -- 巅峰赛
	21, -- 决赛
	29,
	32, -- 多阵容pvp
	33,
	35
},

GameLineTypeCKR = {
	309,  --主线战斗
	1020, --竞技场防守
	1112, --冠军赛防守阵容
	1027, --天梯赛防守
	1523 , --跨服冠军赛防守
	2351 , --联盟组队赛防守阵容
	2543 , --
	2930,-- 至尊段位赛
	821,-- 至尊段位赛
	2939,-- 至尊段位赛
	2939,-- 至尊段位赛
	4265,-- 至尊段位赛
	4302,-- 蚁王多阵容
	4302,--切磋
},

GameManyLinetype = {
	32,
	33,
	34
},

GameLineNeedShow = {
	true,
	true,
	false,
	true,
	false,
	true,
	false,
	true,
	false,
	false,
	false,
	true,
	false,
	true
},
GameLineType = {
	1109,    --关卡
	15,    --爬塔
	1110,    --日常副本
	636,    --帮会副本
	647,--无尽试炼
	1111, --排位赛防守阵容
	1112,
	2543,
	2543,
	2543,
},
RaceImage = {
	"common_33.png",
	"common_34.png",
	"common_35.png",
	"common_36.png",
	"common_37.png",
	"common_32.png",
	"common_382.png",
},
HeroTypes = {
	"common_28.png",
	"common_29.png",
	"common_30.png",
	"common_31.png",
},
MAX_HERO_STAR =  6,
FIGHT_TYPE_100	= 100,	--qiecuo
FIGHT_TYPE_1001 = 1001, --挂机关卡
FIGHT_TYPE_2000 = 2000,	--爬塔
FIGHT_TYPE_2001 = 2001,	--炼狱塔
FIGHT_TYPE_2011 = 2011,	--种族科技
FIGHT_TYPE_2012 = 2012,	--种族魔法
FIGHT_TYPE_2013 = 2013,	--种族格斗
FIGHT_TYPE_2014 = 2014,	--种族光
FIGHT_TYPE_2015 = 2015,	--种族暗
FIGHT_TYPE_2002 = 2002, --炼狱塔挑战塔主
FIGHT_TYPE_2003 = 2003,	--猎人x试炼
FIGHT_TYPE_2004 = 2004,	--蚁王
FIGHT_TYPE_3000 = 3000, --日常副本
FIGHT_TYPE_3001 = 3001, --无尽试炼
FIGHT_TYPE_3002 = 3002, --位面
FIGHT_TYPE_3003 = 3003, --星河试炼
FIGHT_TYPE_4000 = 4000,	--公会副本
FIGHT_TYPE_4002 = 4002,	--公会战
FIGHT_TYPE_4003 = 4003,	--公会boss
FIGHT_TYPE_5000 = 5000, --竞技场挑战
FIGHT_TYPE_5002 = 5002, --天梯挑战
FIGHT_TYPE_5004 = 5004, --多阵容跨服
FIGHT_TYPE_6001 = 6001, --混沌之境
FIGHT_TYPE_6002 = 6002, --次元逆袭
FIGHT_TYPE_8000 = 8000, --觉醒试炼 活动
FIGHT_TYPE_10000 = 10000, --试炼 活动
FIGHT_TYPE_9000 = 9000, --幻境迷宫
FIGHT_TYPE_9999 = 9999, 
FIGHT_TYPE_7001 = 7001,  --组队赛
FIGHT_TYPE_10001 = 10001,--神器活动挑战
FIGHT_TYPE_12000 = 12000,--岐山之战
FIGHT_TYPE_10002 = 10002,--全民竞技场
FIGHT_TYPE_13001 = 13001,--至尊段位赛
FIGHT_TYPE_13002 = 13002,--至尊段位赛 - 预赛
FIGHT_TYPE_13003 = 13003,--至尊段位赛 - 决赛
FIGHT_TYPE_14001 = 14001,--远征
FIGHT_TYPE_17000 = 17000,--决斗王国
FIGHT_TYPE_18000 = 18000,--专属骰子
FIGHT_TYPE_3004 = 3004,--秽土转生
FIGHT_TYPE_19000 = 19000,-- 石之海
FIGHT_TYPE_5005 = 5005,--连胜挑战
FIGHT_TYPE_5006 = 5006,--艾恩葛朗特
}


return GameConst
