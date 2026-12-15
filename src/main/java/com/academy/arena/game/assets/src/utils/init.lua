local event = g_requireByDecode("src.utils.eventMgr")
event.instance = nil
G_event = event:getInstance()

local ItemAll = g_requireByDecode("src.app.util.ItemAll")
ItemAll.instance = nil
G_ItemAll = ItemAll:getInstance()

g_classPath = {}

function initCacheFile()

    cache = { "ItemCache", "HeroCache", "PlayerCache", "ShopCache", "ChapterCache", "MailCache", "ChatCahe",
        "HistoryCache", "GuildCache",
        "InstanceCache", "FriendCache", "HandbookCache", "ActivityCache", "HeadCache", "RechargeCache", "PlanewarCache",
        "ArtifactCache",
        'ArenaCache', 'ArenaHighCache', 'FightCache', 'AdventureCache', 'ZoneCache', 'MazeCache', 'SkeletonCache',
        'TrainingCache', 'ZoneChampion',

        'SacristyCache', 'MissionCache', 'ResonanceCache', 'HeartenCache', 'RankCache', 'VideoCache', "vipCache",
        'SkinCache', "TowerPurgatoryCache",
        'ExpeditionCache', 'CardCache', 'TopCompetitionCache','CrosspvpCache',
        "TreasureCache", "DuelkingCache", "TeamCache", "ContestCache", 'DueldiskCache', 'ExclusiveCache', 'ChessCache',
        'FavorCache', 'supportVehicleCache','orbmentCache','AinGrandeCache','ForceFightCache',
        "ConquerCache", "RaceTowerCache","ThreeWaysCache" } --"LoginCache",

    for i, v in pairs(cache) do
        g_packageloadedBydecode('src.cache.' .. v)
        -- print("-=-=-=-=-=-",'src.cache.'..v)
    end

    -- package.loaded['src.cache.GuildCache']  = nil

    --cache
    LoginCache = g_requireByDecode("src.cache.LoginCache")
    ItemCache = g_requireByDecode("src.cache.ItemCache")
    HeroCache = g_requireByDecode("src.cache.HeroCache")
    PlayerCache = g_requireByDecode("src.cache.PlayerCache")
    ShopCache = g_requireByDecode("src.cache.ShopCache")
    ChapterCache = g_requireByDecode("src.cache.ChapterCache")
    MailCache = g_requireByDecode("src.cache.MailCache")
    ChatCahe = g_requireByDecode("src.cache.ChatCahe")
    HistoryCache = g_requireByDecode("src.cache.HistoryCache")
    GuildCache = g_requireByDecode("src.cache.GuildCache")
    InstanceCache = g_requireByDecode("src.cache.InstanceCache")
    FriendCache = g_requireByDecode("src.cache.FriendCache")
    HandbookCache = g_requireByDecode("src.cache.HandbookCache")
    ActivityCache = g_requireByDecode("src.cache.ActivityCache")
    HeadCache = g_requireByDecode("src.cache.HeadCache")
    RechargeCache = g_requireByDecode("src.cache.RechargeCache")
    PlanewarCache = g_requireByDecode("src.cache.PlanewarCache")
    ArtifactCache = g_requireByDecode("src.cache.ArtifactCache")
    ArenaCache = g_requireByDecode("src.cache.ArenaCache")
    ArenaHighCache = g_requireByDecode("src.cache.ArenaHighCache")
    FightCache = g_requireByDecode("src.cache.FightCache")
    AdventureCache = g_requireByDecode("src.cache.AdventureCache") --无尽试炼
    ZoneCache = g_requireByDecode("src.cache.ZoneCache")
    MazeCache = g_requireByDecode("src.cache.MazeCache")
    SkeletonCache = g_requireByDecode("src.app.util.SkeletonCache")
    TrainingCache = g_requireByDecode("src.cache.TrainingCache")
    ZoneChampion = g_requireByDecode("src.cache.ZoneChampion")
    SacristyCache = g_requireByDecode("src.cache.SacristyCache")
    MissionCache = g_requireByDecode("src.cache.MissionCache")
    ResonanceCache = g_requireByDecode("src.cache.ResonanceCache")
    HeartenCache = g_requireByDecode("src.cache.HeartenCache")
    VideoCache = g_requireByDecode("src.cache.VideoCache")
    vipCache = g_requireByDecode("src.cache.vipCache")
    RankCache = g_requireByDecode("src.cache.RankCache")
    TowerPurgatoryCache = g_requireByDecode("src.cache.TowerPurgatoryCache")
    SkinCache = g_requireByDecode("src.cache.SkinCache")
    TeamCache = g_requireByDecode("src.cache.TeamCache")
    TreasureCache = g_requireByDecode("src.cache.TreasureCache")
    DuelkingCache = g_requireByDecode("src.cache.DuelkingCache")
    ContestCache = g_requireByDecode("src.cache.ContestCache")
    CompetitionCache = g_requireByDecode("src.cache.CompetitionCache")
    TopCompetitionCache = g_requireByDecode("src.cache.TopCompetitionCache")
    CardCache = g_requireByDecode("src.cache.CardCache")
    ExpeditionCache = g_requireByDecode("src.cache.ExpeditionCache")
    DueldiskCache = g_requireByDecode("src.cache.DueldiskCache")
    ExclusiveCache = g_requireByDecode("src.cache.ExclusiveCache")
    ChessCache = g_requireByDecode("src.cache.ChessCache")
    FavorCache = g_requireByDecode("src.cache.FavorCache")
    supportVehicleCache = g_requireByDecode("src.cache.supportVehicleCache")
    RaceTowerCache = g_requireByDecode("src.cache.RaceTowerCache")
    ConquerCache = g_requireByDecode("src.cache.ConquerCache")
    RebirthCache = g_requireByDecode("src.cache.RebirthCache")
    CrosspvpCache = g_requireByDecode("src.cache.CrosspvpCache")
    ThreeWaysCache = g_requireByDecode("src.cache.ThreeWaysCache")
    orbmentCache = g_requireByDecode("src.cache.orbmentCache")
    AinGrandeCache = g_requireByDecode("src.cache.AinGrandeCache")
    ForceFightCache = g_requireByDecode("src.cache.ForceFightCache")
    FightCache.updateTime() --FightCache被重载，重新解绑并绑定
    ArtifactCache.initTable()

end

-- function initFirstSceneScripts()

help = reRequire("help", "src.utils.help")

if device.platform == "android" then
    luaj = g_requireByDecode "cocos.cocos2d.luaj" --引入luaj
end

if device.platform == "android" then
    SdkManager = reRequire("SdkManager", "src.app.sdk.android.SdkManager")
elseif device.platform == "ios" then
    SdkManager = reRequire("SdkManager", "src.app.sdk.ios.SdkManager")
end

UILoadResouse = reRequire("UILoadResouse", "src.utils.UILoadResouse")
ListCell = reRequire("ListCell", "src.utils.ListCell")

UIBase = reRequire("UIBase", "src.utils.UIBase")
UIErrorCode = reRequire("UIErrorCode", "src.utils.UIErrorCode")

LocalData = g_requireByDecode("src.cache.LocalData")

AudioUtils = reRequire("AudioUtils", "src.utils.AudioUtils")
GameUserDefault = reRequire("GameUserDefault", "src.utils.GameUserDefault")

-- login
g_classPath["Logo"] = "src.app.login.Logo"
g_classPath["UILogin"] = "src.app.login.UILogin"
g_classPath["UILoginNotice"] = "src.app.util.UILoginNotice"
g_classPath["UILoginMain"] = "src.app.login.UILoginMain"
g_classPath["UILoginAgree"] = "src.app.login.UILoginAgree"
g_classPath["UILoading"] = "src.app.util.UILoading"
g_classPath["UIRole"] = "src.app.login.UIRole"
g_classPath["UILoginServer"] = "src.app.login.UILoginServer"
g_classPath["UIRightAgeTips"] = "src.app.login.UIRightAgeTips"
-- g_classPath["UILoginArea"] = "src.app.login.UILoginArea"
-- g_classPath["UILoginLanguage"] = "src.app.login.UILoginLanguage"
g_classPath["UIOpenAgreement"] = "src.app.login.UIOpenAgreement"
g_classPath["UILoginExpend"] = "src.app.login.UILoginExpend"

g_classPath["UIRealName"] = "src.app.login.UIRealName"
--daily
g_classPath["UIDailyComplete"] = "src.app.daily.UIDailyComplete"
g_classPath["UITipsDaily"] = "src.app.daily.UITipsDaily"

g_classPath["sdk"] = "src.app.sdk.sdk"
g_classPath["Item"] = "src.app.util.Item"
g_classPath["UIAnimation"] = "src.app.util.UIAnimation"

UIReward = reRequire("UIReward", "src.app.util.UIReward")
g_classPath["UIRewardNew"] = "src.app.util.UIRewardNew"
g_classPath["UILevelRewardBox"] = "src.app.util.UILevelRewardBox"

ItemEquip = reRequire("ItemEquip", "src.app.util.ItemEquip")
ItemGoldEquip = reRequire("ItemGoldEquip", "src.app.util.ItemGoldEquip")
ItemImprint = reRequire("ItemImprint", "src.app.util.ItemImprint")
ItemPet = reRequire("ItemPet", "src.app.util.ItemPet")
ItemShards = reRequire("ItemShards", "src.app.util.ItemShards")
ItemShow = reRequire("ItemShow", "src.app.util.ItemShow")
ItemHero = reRequire("ItemHero", "src.app.util.ItemHero")
ItemDuelCard = reRequire("ItemDuelCard", "src.app.util.ItemDuelCard")

Skill = reRequire("Skill", "src.app.util.Skill")
Float = reRequire("Float", "src.app.util.Float")
g_classPath["UIPlayerLevelUp"] = "src.app.util.UIPlayerLevelUp"
g_classPath["UIDebug"] = "src.app.util.UIDebug"
g_classPath["UITips"] = "src.app.util.UITips"
g_classPath["UITipsList"] = "src.app.util.UITipsList"
RichText = reRequire("RichText", "src.app.util.RichText")
UISureAgain = reRequire("UISureAgain", "src.app.util.UISureAgain")
g_classPath["UISureAgainCommon"] = "src.app.util.UISureAgainCommon"
g_classPath["UISureAgainCost"] = "src.app.util.UISureAgainCost"
UIMessageList = reRequire("UIMessageList", "src.app.util.UIMessageList")
UISureAgainUnloads = reRequire("UISureAgainUnloads", "src.app.util.UISureAgainUnloads")
-- g_classPath["PushManager"] = "src.app.util.PushManager"
GameConst = reRequire("GameConst", "src.app.util.GameConst")
g_classPath["UIFastBuy"] = "src.app.util.UIFastBuy"
g_classPath["UIFightUp"] = "src.app.util.UIFightUp"
g_classPath["UIGetAway"] = "src.app.util.UIGetAway"
GameEffect = reRequire("GameEffect", "src.app.util.GameEffect")
g_classPath["UIUpdate"] = "src.app.util.UIUpdate"
g_classPath["UIOpenSystem"] = "src.app.util.UIOpenSystem"
g_classPath["UIRaceLampConsole"] = "src.app.util.UIRaceLampConsole"

g_classPath["UITipsEquip"] = "src.app.tips.UITipsEquip"
g_classPath["UITipsSkill"] = "src.app.tips.UITipsSkill"
g_classPath["UITipsSell"] = "src.app.tips.UITipsSell"
g_classPath["UITipsItem"] = "src.app.tips.UITipsItem"
g_classPath["UITipsRunes"] = "src.app.tips.UITipsRunes"
g_classPath["UITipsSelect"] = "src.app.tips.UITipsSelect"
g_classPath["UITipsTreasure"] = "src.app.tips.UITipsTreasure"
g_classPath["UITipsTreasureType"] = "src.app.tips.UITipsTreasureType"
g_classPath["UITipsTreasureDetail"] = "src.app.tips.UITipsTreasureDetail"
g_classPath["UITipsCard"] = "src.app.tips.UITipsCard"
g_classPath["UITipsDuelCard"] = "src.app.tips.UITipsDuelCard"

g_classPath["UIVipUp"] = "src.app.mainhome.UIVipUp"
g_classPath["UIMainHomeTitle"] = "src.app.mainhome.UIMainHomeTitle"
g_classPath["UIMainHomeChat"] = "src.app.mainhome.UIMainHomeChat"
g_classPath["UIMainHome"] = "src.app.mainhome.UIMainHome"
g_classPath["UIChat"] = "src.app.mainhome.UIChat"
g_classPath["UIChatAdd"] = "src.app.mainhome.UIChatAdd"
--city
g_classPath["UICity"] = "src.app.city.UICity"
g_classPath["UIActivityHunter"] = "src.app.city.UIActivityHunter"
g_classPath["UIActivityHunterUp"] = "src.app.city.UIActivityHunterUp"
Hero = reRequire("Hero", "src.app.fight.Hero")
Weapon = reRequire("Weapon", "src.app.fight.Weapon")
Hearten = reRequire("Hearten", "src.app.fight.Hearten")
Dueldisk = reRequire("Dueldisk", "src.app.fight.Dueldisk")
UITheFirst = reRequire("UITheFirst", "src.app.thefirst.UITheFirst")
UIFirstHero = reRequire("UIFirstHero", "src.app.thefirst.UIFirstHero")
UIFirstWeapon = reRequire("UIFirstWeapon", "src.app.thefirst.UIFirstWeapon")
UICombat = reRequire("UICombat", "src.app.fight.UICombat")
UIBigMove = reRequire("UIBigMove", "src.app.fight.UIBigMove")
UIBigMoveNew = reRequire("UIBigMoveNew", "src.app.fight.UIBigMoveNew")
UIWin = reRequire("UIWin", "src.app.fight.UIWin")
UILose = reRequire("UILose", "src.app.fight.UILose")
UIGuideFirst = reRequire("UIGuideFirst", "src.app.guide.UIGuideFirst")
UILine = reRequire("UILine", "src.app.hook.UILine")

g_classPath["UIFightUp"] = "src.app.fight.UIFightUp"
g_classPath["UILevelUp"] = "src.app.fight.UILevelUp"
g_classPath["UIBulletin"] = "src.app.bulletin.UIBulletin"
-- end

-- initFirstSceneScripts()

--UICongratulations
--g_classPath["UICongratulations"] = "src.app.congratulations.UICongratulations"

-- function initScene2Scripts()
if g_is_ios_check then
    g_classPath["UIStory"] = "src.app.story.UIStory"
    g_classPath["UIStoryCatalog"] = "src.app.story.UIStoryCatalog"
end
g_classPath["UIDaily"] = "src.app.daily.UIDaily"
g_classPath["UIDailyDetails"] = "src.app.daily.UIDailyDetails"
g_classPath["UIPlayerInfo"] = "src.app.util.UIPlayerInfo"
g_classPath["UISpriteNew"] = "src.app.util.UISpriteNew"
g_classPath["UIPlayerSpriteInfo"] = "src.app.util.UIPlayerSpriteInfo"
g_classPath["UIItemTip"] = "src.app.util.UIItemTip"
g_classPath["UIRaceLamp"] = "src.app.util.UIRaceLamp"
g_classPath["UISureAgainSellItem"] = "src.app.util.UISureAgainSellItem"
g_classPath["UISureTips"] = "src.app.util.UISureTips"
g_classPath["UIAddBuy"] = "src.app.util.UIAddBuy"
g_classPath["BuffTips"] = "src.app.util.BuffTips"
g_classPath["UISureEatTips"] = "src.app.util.UISureEatTips"
g_classPath["UIVipLevelUp"] = "src.app.util.UIVipLevelUp"
g_classPath["UIRecommend"] = "src.app.util.UIRecommend"
g_classPath["UIBigReward"] = "src.app.util.UIBigReward"
g_classPath["UIRewardBox"] = "src.app.util.UIRewardBox"

g_classPath["UIHookReward"] = "src.app.fight.UIHookReward"
g_classPath["UIHookDropShow"] = "src.app.fight.UIHookDropShow"
g_classPath["UIHookFunction"] = "src.app.fight.UIHookFunction"
g_classPath["UIHookPassReward"] = "src.app.fight.UIHookPassReward"
g_classPath["UIChapterRewardBox"] = "src.app.fight.UIChapterRewardBox"
g_classPath["UILineReward"] = "src.app.fight.UILineReward"
g_classPath["UIHelpTask"] = "src.app.fight.UIHelpTask"
g_classPath["UIAnnouncement"] = "src.app.login.UIAnnouncement"

g_classPath["UIHookHunter"] = "src.app.hook.UIHookHunter"
g_classPath["UIHookHunterRank"] = "src.app.hook.UIHookHunterRank"
g_classPath["UIHookHunterFight"] = "src.app.hook.UIHookHunterFight"
g_classPath["UIHookHunterShop"] = "src.app.hook.UIHookHunterShop"
g_classPath["UIHookHunterSweep"] = "src.app.hook.UIHookHunterSweep"

g_classPath["UIHookAntMan"] = "src.app.hook.UIHookAntMan"
g_classPath["UIHookAntManFight"] = "src.app.hook.UIHookAntManFight"
g_classPath["UIHookAntManRank"] = "src.app.hook.UIHookAntManRank"

g_classPath["UICall"] = "src.app.call.UICall"
g_classPath["UICallKeep"] = "src.app.call.UICallKeep"
g_classPath["UICallNew"] = "src.app.call.UICallNew"
g_classPath["UICallTips"] = "src.app.call.UICallTips"
g_classPath["UICallShowTips"] = "src.app.call.UICallShowTips"
g_classPath["UIObtain"] = "src.app.call.UIObtain"
g_classPath["UIHighCall"] = "src.app.call.UIHighCall"
g_classPath["UIHighCallCard"] = "src.app.call.UIHighCallCard"
g_classPath["UIShopRetail"] = "src.app.call.UIShopRetail"
g_classPath["UIMail"] = "src.app.email.UIMail"
g_classPath["UIMailReward"] = "src.app.email.UIMailReward"
g_classPath["UIObtainNew"] = "src.app.call.UIObtainNew"

--UIRank
g_classPath["UIRank"] = "src.app.rank.UIRank"

g_classPath["UIArenaRank"] = "src.app.rank.UIArenaRank"
g_classPath["UIFightRank"] = "src.app.rank.UIFightRank"
g_classPath["UILevelRank"] = "src.app.rank.UILevelRank"
g_classPath["UITowerRank"] = "src.app.rank.UITowerRank"
g_classPath["UIGuildRank"] = "src.app.guild.UIGuildRank"
g_classPath["UIRankReward"] = "src.app.rank.UIRankReward"
g_classPath["UIRankShow"] = "src.app.rank.UIRankShow"

--UITask
g_classPath["UITask"] = "src.app.task.UITask"

--UIRule
g_classPath["UIRule"] = "src.app.rule.UIRule"

--UIHandbook
g_classPath["UIHandbook"] = "src.app.handbook.UIHandbook"
g_classPath["UIHandbookStory"] = "src.app.handbook.UIHandbookStory"

--
g_classPath["UIBackOff"] = "src.app.back.UIBackOff"
g_classPath["UIBackOffChoice"] = "src.app.back.UIBackOffChoice"
--UISevenDays
g_classPath["UISevenDays"] = "src.app.sign.UISevenDays"
-- utils

--
g_classPath["UIRisks"] = "src.app.risks.UIRisks"
g_classPath["UIRisksDispatch"] = "src.app.risks.UIRisksDispatch"
--equip
g_classPath["UIEquip"] = "src.app.equip.UIEquip"
g_classPath["UIEquipRuneSelect"] = "src.app.equip.UIEquipRuneSelect"
g_classPath["UIEquipSmelReward"] = "src.app.equip.UIEquipSmelReward"
g_classPath["UIEquipSynthesizes"] = "src.app.equip.UIEquipSynthesizes"
g_classPath["UIEquipRune"] = "src.app.equip.UIEquipRune"
g_classPath["UIEquipRuneList"] = "src.app.equip.UIEquipRuneList"
g_classPath["UIEquipRuneWin"] = "src.app.equip.UIEquipRuneWin"
g_classPath["UIEquipRecord"] = "src.app.equip.UIEquipRecord"
g_classPath["UIRuneRecast"] = "src.app.equip.UIRuneRecast"
g_classPath["UIRuneSkillSelect"] = "src.app.equip.UIRuneSkillSelect"
g_classPath["UIMyHeroSkill"] = "src.app.equip.UIMyHeroSkill"
--setting
g_classPath["UISetUp"] = "src.app.setting.UISetUp"

g_classPath["UIFight"] = "src.app.fight.UIFight"

g_classPath["UIFastFighting"] = "src.app.fight.UIFastFighting"
g_classPath["UIHangUp"] = "src.app.fight.UIHangUp"
g_classPath["UIMyHeroAttribute"] = "src.app.fight.UIMyHeroAttribute"
g_classPath["UIFightData"] = "src.app.fight.UIFightData"
g_classPath["UIHookExp"] = "src.app.fight.UIHookExp"
g_classPath["UIBuff"] = "src.app.fight.UIBuff"
g_classPath["UIBuffShow"] = "src.app.fight.UIBuffShow"

g_classPath["UILucky"] = "src.app.city.UILucky"
g_classPath["UILuckyReward"] = "src.app.city.UILuckyReward"
g_classPath["UIChaos"] = "src.app.city.UIChaos"
g_classPath["UIChaosMain"] = "src.app.city.UIChaosMain"
g_classPath["UIChaosRank"] = "src.app.city.UIChaosRank"
g_classPath["UIChaosTips"] = "src.app.city.UIChaosTips"
UIResearch = reRequire("UIResearch", "src.app.city.UIResearch")
g_classPath["UIResearchReward"] = "src.app.city.UIResearchReward"
g_classPath["UIResearchSure"] = "src.app.city.UIResearchSure"
g_classPath["UIResearchChoice"] = "src.app.city.UIResearchChoice"

--tips
-- bag
g_classPath["UIBag"] = "src.app.bag.UIBag"
g_classPath["UIBagSellHero"] = "src.app.bag.UIBagSellHero"
g_classPath["UIBagSellEquip"] = "src.app.bag.UIBagSellEquip"
g_classPath["UIBagSellGod"] = "src.app.bag.UIBagSellGod"
g_classPath["UIBagUse"] = "src.app.bag.UIBagUse"
g_classPath["UIMyHeroBag"] = "src.app.bag.UIMyHeroBag"
g_classPath["UIMyHeroSacristyStrong"] = "src.app.bag.UIMyHeroSacristyStrong"
g_classPath["UIMyHeroSacristyStrongUp"] = "src.app.bag.UIMyHeroSacristyStrongUp"
g_classPath["UITipsCompose"] = "src.app.bag.UITipsCompose"
g_classPath["UITipsResolve"] = "src.app.bag.UITipsResolve"
g_classPath["UIMyHeroFavor"] = "src.app.bag.UIMyHeroFavor"
g_classPath["UIMyHeroFavorGiftTips"] = "src.app.bag.UIMyHeroFavorGiftTips"
g_classPath["UIMyHeroFavorGift"] = "src.app.bag.UIMyHeroFavorGift"
g_classPath["UIMyHeroFavorGiftUp"] = "src.app.bag.UIMyHeroFavorGiftUp"
g_classPath["UIMyHeroFavorReturn"] = "src.app.bag.UIMyHeroFavorReturn"
g_classPath["UIMyHeroFavorTips"] = "src.app.bag.UIMyHeroFavorTips"
g_classPath["UIMyHeroFavorUp"] = "src.app.bag.UIMyHeroFavorUp"
g_classPath["UIMyHeroHelpUp"] = "src.app.bag.UIMyHeroHelpUp"
g_classPath["UIMyHeroHelpUpSuc"] = "src.app.bag.UIMyHeroHelpUpSuc"
g_classPath["UIMyHeroHelpExchange"] = "src.app.bag.UIMyHeroHelpExchange"
g_classPath["UIMyHeroHelpSuccess"] = "src.app.bag.UIMyHeroHelpSuccess"


--UIArena
g_classPath["UIArena"] = "src.app.arena.UIArena"
g_classPath["UIArenaMain"] = "src.app.arena.UIArenaMain"
g_classPath["UIArenaVideo"] = "src.app.arena.UIArenaVideo"
g_classPath["UIArenaEnd"] = "src.app.arena.UIArenaEnd"
g_classPath["UIArenaInfor"] = "src.app.arena.UIArenaInfor"
g_classPath["UIArenaBuy"] = "src.app.arena.UIArenaBuy"
g_classPath["UIArenaHigh"] = "src.app.arena.UIArenaHigh"
g_classPath["UIArenaHighBili"] = "src.app.arena.UIArenaHighBili"
g_classPath["UIArenaHighGuess"] = "src.app.arena.UIArenaHighGuess"
g_classPath["UIArenaHighGuessCost"] = "src.app.arena.UIArenaHighGuessCost"
g_classPath["UIArenaHighRecords"] = "src.app.arena.UIArenaHighRecords"
g_classPath["UIArenaHighReward"] = "src.app.arena.UIArenaHighReward"
g_classPath["UIArenaHighSettle"] = "src.app.arena.UIArenaHighSettle"
g_classPath["UIArenaHighRank"] = "src.app.arena.UIArenaHighRank"
g_classPath["UIArenaHighWiner"] = "src.app.arena.UIArenaHighWiner"
g_classPath["UIArenaHighTips"] = "src.app.arena.UIArenaHighTips"
g_classPath["UIArenaHighBiliShow"] = "src.app.arena.UIArenaHighBiliShow"
-- g_classPath["Countdown"] = "src.app.risks.Countdown"

-- myHero
UIMyHero = reRequire("UIMyHero", "src.app.myHero.UIMyHero")
g_classPath["UIMyHeroEquip"] = "src.app.myHero.UIMyHeroEquip"
g_classPath["UIMyHeroUp"] = "src.app.myHero.UIMyHeroUp"
g_classPath["UIMyHeroAdvance"] = "src.app.myHero.UIMyHeroAdvance"
g_classPath["UIMyHeroAdvanceSuccess"] = "src.app.myHero.UIMyHeroAdvanceSuccess"
g_classPath["UISkillActivate"] = "src.app.myHero.UISkillActivate"
g_classPath["UIMyHeroStarUP"] = "src.app.myHero.UIMyHeroStarUP"
g_classPath["UIFightUpNum"] = "src.app.myHero.UIFightUpNum"
g_classPath["UIMyHeroRune"] = "src.app.myHero.UIMyHeroRune"
g_classPath["UIMyHeroGift"] = "src.app.myHero.UIMyHeroGift"
g_classPath["UIMyHeroSkillUp"] = "src.app.myHero.UIMyHeroSkillUp"
g_classPath["UIHeroUniqueDataList"] = "src.app.myHero.UIHeroUniqueDataList"
g_classPath["UIHeroUniqueOpen"] = "src.app.myHero.UIHeroUniqueOpen"
g_classPath["UIHeroUniqueRaise"] = "src.app.myHero.UIHeroUniqueRaise"
g_classPath["UIHeroUniqueRaiseSuc"] = "src.app.myHero.UIHeroUniqueRaiseSuc"
g_classPath["UITipsHeroUnique"] = "src.app.myHero.UITipsHeroUnique"
g_classPath["UIHeroUniqueResolve"] = "src.app.myHero.UIHeroUniqueResolve"
g_classPath["UIHeroUniqueUp"] = "src.app.myHero.UIHeroUniqueUp"
g_classPath["UIHeroUniqueSell"] = "src.app.myHero.UIHeroUniqueSell"
g_classPath["UIHeroUniqueBili"] = "src.app.myHero.UIHeroUniqueBili"
g_classPath["UIMyHeroNextRasie"] = "src.app.myHero.UIMyHeroNextRasie"
g_classPath["UIMyHeroNextUp"] = "src.app.myHero.UIMyHeroNextUp"
g_classPath["UIMyHeroNextUnlock"] = "src.app.myHero.UIMyHeroNextUnlock"
g_classPath["UIMyHeroNextChange"] = "src.app.myHero.UIMyHeroNextChange"
g_classPath["UIMyHeroNextSelect"] = "src.app.myHero.UIMyHeroNextSelect"

g_classPath["UIHeroUpload"] = "src.app.myHero.UIHeroUpload"
g_classPath["UIHeroUploadAchivement"] = "src.app.myHero.UIHeroUploadAchivement"
g_classPath["UIHeroUploadConfirm"] = "src.app.myHero.UIHeroUploadConfirm"
g_classPath["UIHeroUploadFall"] = "src.app.myHero.UIHeroUploadFall"
g_classPath["UIHeroUploadSelect"] = "src.app.myHero.UIHeroUploadSelect"
g_classPath["UIMyHeroUpload"] = "src.app.myHero.UIMyHeroUpload"


g_classPath["UIMyHeroFollower"] = "src.app.myHero.UIMyHeroFollower"
g_classPath["UIMyHeroFollowerUp"] = "src.app.myHero.UIMyHeroFollowerUp"
g_classPath["UIMyHeroFollowerResolve"] = "src.app.myHero.UIMyHeroFollowerResolve"
g_classPath["UIMyHeroFollowerRank"] = "src.app.myHero.UIMyHeroFollowerRank"
g_classPath["UIMyHeroFollowerRankList"] = "src.app.myHero.UIMyHeroFollowerRankList"

g_classPath["UIStand"] = "src.app.myHero.UIStand"
g_classPath["UIStandActivate"] = "src.app.myHero.UIStandActivate"
g_classPath["UIStandChange"] = "src.app.myHero.UIStandChange"
g_classPath["UIStandDevelop"] = "src.app.myHero.UIStandDevelop"
g_classPath["UIStandActive"] = "src.app.myHero.UIStandActive"
g_classPath["UIStandTips"] = "src.app.myHero.UIStandTips"

--aid
g_classPath["UIAidProject"] = "src.app.myHero.UIAidProject"
g_classPath["UIAidProjectSkill"] = "src.app.myHero.UIAidProjectSkill"
g_classPath["UIAidProjectSuccess"] = "src.app.myHero.UIAidProjectSuccess"
g_classPath["UIAidProjectWin"] = "src.app.myHero.UIAidProjectWin"

g_classPath["UIHook"] = "src.app.hook.UIHook"
HookHero = reRequire("HookHero", "src.app.hook.HookHero")
g_classPath["UIMyHeroRestraint"] = "src.app.hook.UIMyHeroRestraint"
g_classPath["UILineArray"] = "src.app.hook.UILineArray"
g_classPath["UIActivityHook"] = "src.app.hook.UIActivityHook"
g_classPath["UIEquipSoul"] = "src.app.myHero.UIEquipSoul"
g_classPath["UIEquipSoulTip"] = "src.app.myHero.UIEquipSoulTip"
g_classPath["UIEquipSoulUp"] = "src.app.myHero.UIEquipSoulUp"
g_classPath["UIEquilSoulSelect"] = "src.app.myHero.UIEquilSoulSelect"
g_classPath["UIMyHeroSacristyTips"] = "src.app.myHero.UIMyHeroSacristyTips"
g_classPath["UIMyHeroSacristyUp"] = "src.app.myHero.UIMyHeroSacristyUp"
g_classPath["UIMyHeroSacristySelect"] = "src.app.myHero.UIMyHeroSacristySelect"
g_classPath["UIMyHeroSacristyReset"] = "src.app.myHero.UIMyHeroSacristyReset"
g_classPath["UIMyHeroSacristy"] = "src.app.myHero.UIMyHeroSacristy"
g_classPath["UIMyHeroRebirth"] = "src.app.myHero.UIMyHeroRebirth"
g_classPath["UIMyHeroSkin"] = "src.app.myHero.UIMyHeroSkin"
g_classPath["UIMyHeroSkinMax"] = "src.app.myHero.UIMyHeroSkinMax"
g_classPath["UIMyHeroSkinGet"] = "src.app.myHero.UIMyHeroSkinGet"
g_classPath["UIComment"] = "src.app.myHero.UIComment"
--friend
g_classPath["UIFriend"] = "src.app.friend.UIFriend"
g_classPath["UIFriendFind"] = "src.app.friend.UIFriendFind"
--shop
g_classPath["UIShopCentre"] = "src.app.shop.UIShopCentre"
g_classPath["UIShop"] = "src.app.shop.UIShop"
g_classPath["UIShopBuy"] = "src.app.shop.UIShopBuy"
g_classPath["UIShopAuto"] = "src.app.shop.UIShopAuto"
g_classPath["UIServerShop"] = "src.app.shop.UIServerShop"

--g_classPath["UIShopAuto"] = "src.app.shop.UIShopAuto"
--g_classPath["UIShopAutoList"] = "src.app.shop.UIShopAutoList"

g_classPath["UIWorldLv"] = "src.app.worldLv.UIWorldLv"
g_classPath["UIRaceLampConsole"] = "src.app.bulletin.UIRaceLampConsole"
g_classPath["UIStronger"] = "src.app.stronger.UIStronger"
g_classPath["UIStrongerRefer"] = "src.app.stronger.UIStrongerRefer"
g_classPath["UIMap"] = "src.app.map.UIMap"
g_classPath["UIMapDes"] = "src.app.map.UIMapDes"
--
g_classPath["UIMartialArts"] = "src.app.martial.UIMartialArts"
g_classPath["UIMartialArtsBuy"] = "src.app.martial.UIMartialArtsBuy"
g_classPath["UIMartialArtsChallenge"] = "src.app.martial.UIMartialArtsChallenge"
g_classPath["UIMartialArtsRank"] = "src.app.martial.UIMartialArtsRank"
g_classPath["UIMartialArtsReport"] = "src.app.martial.UIMartialArtsReport"
g_classPath["UIMartialArtsReward"] = "src.app.martial.UIMartialArtsReward"
g_classPath["UIMartialArtsShop"] = "src.app.martial.UIMartialArtsShop"
g_classPath["UIMartialArtsSure"] = "src.app.martial.UIMartialArtsSure"
g_classPath["UIMartialArtsTop"] = "src.app.martial.UIMartialArtsTop"
g_classPath["UIMartialArtsWin"] = "src.app.martial.UIMartialArtsWin"
--guild
g_classPath["UIGuildApplyList"] = "src.app.guild.UIGuildApplyList"
g_classPath["UIGuildBuild"] = "src.app.guild.UIGuildBuild"
g_classPath["UIGuildCreate"] = "src.app.guild.UIGuildCreate"
g_classPath["UIGuildGame"] = "src.app.guild.UIGuildGame"
g_classPath["UIGuildGameReward"] = "src.app.guild.UIGuildGameReward"
g_classPath["UIGuildHall"] = "src.app.guild.UIGuildHall"
g_classPath["UIGuildHome"] = "src.app.guild.UIGuildHome"
g_classPath["UIGuildInheritRank"] = "src.app.guild.UIGuildInheritRank"
g_classPath["UIGuildJob"] = "src.app.guild.UIGuildJob"
g_classPath["UIGuildList"] = "src.app.guild.UIGuildList"
g_classPath["UIGuildlSelectHeader"] = "src.app.guild.UIGuildlSelectHeader"
g_classPath["UIGuildMain"] = "src.app.guild.UIGuildMain"
g_classPath["UIGuildMemberInfo"] = "src.app.guild.UIGuildMemberInfo"
g_classPath["UIGuildNotice"] = "src.app.guild.UIGuildNotice"
g_classPath["UIGuildRename"] = "src.app.guild.UIGuildRename"
g_classPath["UIGuildRed"] = "src.app.guild.UIGuildRed"
g_classPath["UIGuildSetJoinNeed"] = "src.app.guild.UIGuildSetJoinNeed"
g_classPath["UIGuildSelectIcon"] = "src.app.guild.UIGuildSelectIcon"
UIGuildSkill = reRequire("UIGuildSkill", "src.app.guild.UIGuildSkill")
g_classPath["UIGuildImpeach"] = "src.app.guild.UIGuildImpeach"
g_classPath["UIGuildOperate"] = "src.app.guild.UIGuildOperate"
g_classPath["UIGuildCopies"] = "src.app.guild.UIGuildCopies"
UIGuildCopiesRank = reRequire("UIGuildCopiesRank", "src.app.guild.UIGuildCopiesRank")
g_classPath["UIGuildCopiesReward"] = "src.app.guild.UIGuildCopiesReward"
g_classPath["UIGuildCopiesEnd"] = "src.app.guild.UIGuildCopiesEnd"
g_classPath["UIGuildSkillReset"] = "src.app.guild.UIGuildSkillReset"
g_classPath["UIGuildSkillUp"] = "src.app.guild.UIGuildSkillUp"
g_classPath["UIGuildSkillLvUp"] = "src.app.guild.UIGuildSkillLvUp"
g_classPath["UIGuildActive"] = "src.app.guild.UIGuildActive"
g_classPath["UIGuildActiveReward"] = "src.app.guild.UIGuildActiveReward"
g_classPath["UIGuildQuit"] = "src.app.guild.UIGuildQuit"
g_classPath["UIGuildAuction"] = "src.app.guild.UIGuildAuction"
g_classPath["UIGuildAuctionList"] = "src.app.guild.UIGuildAuctionList"
g_classPath["UIGuildBoss"] = "src.app.guild.UIGuildBoss"
g_classPath["UIGuildBossRank"] = "src.app.guild.UIGuildBossRank"
g_classPath["UIGuildBossReward"] = "src.app.guild.UIGuildBossReward"
g_classPath["UIGuildBossWin"] = "src.app.guild.UIGuildBossWin"
-- end

-- function initScene3Scripts()
--联盟战
g_classPath["UIGuildWar"] = "src.app.guild.UIGuildWar"
g_classPath["UIGuildWarBox"] = "src.app.guild.UIGuildWarBox"
g_classPath["UIGuildWarChallenge"] = "src.app.guild.UIGuildWarChallenge"
g_classPath["UIGuildWarDef"] = "src.app.guild.UIGuildWarDef"
g_classPath["UIGuildWarList"] = "src.app.guild.UIGuildWarList"
g_classPath["UIGuildWarPrizes"] = "src.app.guild.UIGuildWarPrizes"
g_classPath["UIGuildWarRank"] = "src.app.guild.UIGuildWarRank"
g_classPath["UIGuildWarReward"] = "src.app.guild.UIGuildWarReward"
g_classPath["UIGuildWarShop"] = "src.app.guild.UIGuildWarShop"
g_classPath["UIGuildWarLog"] = "src.app.guild.UIGuildWarLog"
g_classPath["UIGuildWarWin"] = "src.app.guild.UIGuildWarWin"

--段位赛
g_classPath["UISupremeFight"] = "src.app.supreme.UISupremeFight"
g_classPath["UISupremeFightLevel"] = "src.app.supreme.UISupremeFightLevel"
g_classPath["UISupremeFightNow"] = "src.app.supreme.UISupremeFightNow"
g_classPath["UISupremeFightRace"] = "src.app.supreme.UISupremeFightRace"
g_classPath["UISupremeFightRaceList"] = "src.app.supreme.UISupremeFightRaceList"
g_classPath["UISupremeFightWin"] = "src.app.supreme.UISupremeFightWin"
g_classPath["UISupremeLevelDes"] = "src.app.supreme.UISupremeLevelDes"
g_classPath["UISupremeReward"] = "src.app.supreme.UISupremeReward"
g_classPath["UISupremeRewardBuy"] = "src.app.supreme.UISupremeRewardBuy"
g_classPath["UISupremeRewardList"] = "src.app.supreme.UISupremeRewardList"
g_classPath["UISupremeVideo"] = "src.app.supreme.UISupremeVideo"
g_classPath["UISupremeVideoList"] = "src.app.supreme.UISupremeVideoList"
-- 巅峰赛
g_classPath["UISupremeRankReward"] = "src.app.supreme.UISupremeRankReward"
g_classPath["UISupremeRank"] = "src.app.supreme.UISupremeRank"
g_classPath["UISupremePeakTop"] = "src.app.supreme.UISupremePeakTop"
g_classPath["UISupremeVideos"] = "src.app.supreme.UISupremeVideos"
g_classPath["UISupremePeakNow"] = "src.app.supreme.UISupremePeakNow"
g_classPath["UISupremeHeatsWin"] = "src.app.supreme.UISupremeHeatsWin"
g_classPath["UISupremeFightNum"] = "src.app.supreme.UISupremeFightNum"
--决赛
g_classPath["UISupremeFinal"] = "src.app.supreme.UISupremeFinal"
g_classPath["UISupremeFinalBili"] = "src.app.supreme.UISupremeFinalBili"
g_classPath["UISupremeFinalBiliShow"] = "src.app.supreme.UISupremeFinalBiliShow"
g_classPath["UISupremeFinalGuess"] = "src.app.supreme.UISupremeFinalGuess"
g_classPath["UISupremeFinalGuessCost"] = "src.app.supreme.UISupremeFinalGuessCost"
g_classPath["UISupremeFinalTips"] = "src.app.supreme.UISupremeFinalTips"
g_classPath["UISupremeFinalWinner"] = "src.app.supreme.UISupremeFinalWinner"
g_classPath["UISupremeFinalReward"] = "src.app.supreme.UISupremeFinalReward"
g_classPath["UISupremeFinalTop"] = "src.app.supreme.UISupremeFinalTop"
g_classPath["UISupremeFinalList"] = "src.app.supreme.UISupremeFinalList"
g_classPath["UISupremeFinalTips"] = "src.app.supreme.UISupremeFinalTips"
g_classPath["UISupremeFinalGuessWin"] = "src.app.supreme.UISupremeFinalGuessWin"
g_classPath["UISupremeRedBag"] = "src.app.supreme.UISupremeRedBag"

g_classPath["UISupremacy"] = "src.app.supremacy.UISupremacy"
g_classPath["UISupremacyData"] = "src.app.supremacy.UISupremacyData"
g_classPath["UISupremacyFight"] = "src.app.supremacy.UISupremacyFight"
g_classPath["UISupremacyFightNow"] = "src.app.supremacy.UISupremacyFightNow"
g_classPath["UISupremacyShop"] = "src.app.supremacy.UISupremacyShop"
g_classPath["UISupremacyVideo"] = "src.app.supremacy.UISupremacyVideo"
--多阵容王者赛
g_classPath["UIKingWar"] = "src.app.kingwar.UIKingWar"
g_classPath["UIKingWarGuess"] = "src.app.kingwar.UIKingWarGuess"
g_classPath["UIKingWarGuessCost"] = "src.app.kingwar.UIKingWarGuessCost"
g_classPath["UIKingWarRank"] = "src.app.kingwar.UIKingWarRank"
g_classPath["UIKingWarReward"] = "src.app.kingwar.UIKingWarReward"
g_classPath["UIKingWarWiner"] = "src.app.kingwar.UIKingWarWiner"

--guildfight 副本
g_classPath["UIGuildMatch"] = "src.app.guild.UIGuildMatch"
g_classPath["UIGuildRule"] = "src.app.guild.UIGuildRule"
g_classPath["UIGuildLog"] = "src.app.guild.UIGuildLog"
g_classPath["UIGuildReward"] = "src.app.guild.UIGuildReward"
g_classPath["UIGuildWin"] = "src.app.guild.UIGuildWin"
g_classPath["UIGuildFail"] = "src.app.guild.UIGuildFail"
g_classPath["UIGuildHint"] = "src.app.guild.UIGuildHint"

g_classPath["UITower"] = "src.app.tow.UITower"
g_classPath["UITowerMessage"] = "src.app.tow.UITowerMessage"
g_classPath["UITowerVideo"] = "src.app.tow.UITowerVideo"
g_classPath["UITowerEnd"] = "src.app.tow.UITowerEnd"
UITowerRun = reRequire("UITowerRun", "src.app.tow.UITowerRun")
g_classPath["UITowerRace"] = "src.app.tow.UITowerRace"
g_classPath["UIRaceTowerEnd"] = "src.app.tow.UIRaceTowerEnd"
g_classPath["UITowerRaceRank"] = "src.app.tow.UITowerRaceRank"
g_classPath["UIRaceTowerMessage"] = "src.app.tow.UIRaceTowerMessage"
g_classPath["UIRaceTowerTarget"] = "src.app.tow.UIRaceTowerTarget"


g_classPath["UITowerPurgatory"] = "src.app.tow.UITowerPurgatory"
g_classPath["UITowerPurMass"] = "src.app.tow.UITowerPurMass"
g_classPath["UITowerPurTarget"] = "src.app.tow.UITowerPurTarget"
g_classPath["UITowerTarget"] = "src.app.tow.UITowerTarget"
g_classPath["UITowerPurStar"] = "src.app.tow.UITowerPurStar"
g_classPath["UITowerPurKing"] = "src.app.tow.UITowerPurKing"
g_classPath["UITowerChoice"] = "src.app.tow.UITowerChoice"
g_classPath["UITowerPurShop"] = "src.app.tow.UITowerPurShop"
g_classPath["UITowerPurWin"] = "src.app.tow.UITowerPurWin"
g_classPath["UITowerPurVideo"] = "src.app.tow.UITowerPurVideo"
--adventure
g_classPath["UIAdventure"] = "src.app.adventure.UIAdventure"
g_classPath["UIAdventureDaily"] = "src.app.adventure.UIAdventureDaily"
g_classPath["UIAdventureTrial"] = "src.app.adventure.UIAdventureTrial"
g_classPath["UIAdventureTrialRank"] = "src.app.adventure.UIAdventureTrialRank"
g_classPath["UIAdventureTrialReward"] = "src.app.adventure.UIAdventureTrialReward"
g_classPath["UIAdventureTrialHelp"] = "src.app.adventure.UIAdventureTrialHelp"
g_classPath["UIAdventureTrialType"] = "src.app.adventure.UIAdventureTrialType"
g_classPath["UIAdventureTrialSelect"] = "src.app.adventure.UIAdventureTrialSelect"
g_classPath["UIAdventureTrialGet"] = "src.app.adventure.UIAdventureTrialGet"
g_classPath["UIAdventureTrialEnd"] = "src.app.adventure.UIAdventureTrialEnd"
    g_classPath["UIAdventureRebirth"] =  "src.app.adventure.UIAdventureRebirth"
    g_classPath["UIAdventureRebirthFight"] =  "src.app.adventure.UIAdventureRebirthFight"
    g_classPath["UIAdventureRebirthWin"] =  "src.app.adventure.UIAdventureRebirthWin"
    
g_classPath["UITemple"] = "src.app.adventure.UITemple"
g_classPath["UITempleBoss"] = "src.app.adventure.UITempleBoss"
g_classPath["UITempleRecords"] = "src.app.adventure.UITempleRecords"
g_classPath["UITempleReward"] = "src.app.adventure.UITempleReward"

--Champion
g_classPath["UIChampion"] = "src.app.adventure.UIChampion"
g_classPath["UIChampionRevive"] = "src.app.adventure.UIChampionRevive"
g_classPath["UIChampionFight"] = "src.app.adventure.UIChampionFight"
g_classPath["UIChampionBag"] = "src.app.adventure.UIChampionBag"
g_classPath["UIChampionSelect"] = "src.app.adventure.UIChampionSelect"
g_classPath["UIChampionRecover"] = "src.app.adventure.UIChampionRecover"
g_classPath["UIChampionLuckly"] = "src.app.adventure.UIChampionLuckly"
g_classPath["UIChampionShop"] = "src.app.adventure.UIChampionShop"
g_classPath["UIChampionTips"] = "src.app.adventure.UIChampionTips"
g_classPath["UIChampionRaiding"] = "src.app.adventure.UIChampionRaiding"
g_classPath["UIChampionSpriteBag"] = "src.app.adventure.UIChampionSpriteBag"
g_classPath["UIChampionHelp"] = "src.app.adventure.UIChampionHelp"
g_classPath["UIChampionDifficulty"] = "src.app.adventure.UIChampionDifficulty"
g_classPath["UIChampionOver"] = "src.app.adventure.UIChampionOver"
g_classPath["UIChampionSkip"] = "src.app.adventure.UIChampionSkip"
g_classPath["UIChampionOverElse"] = "src.app.adventure.UIChampionOverElse"
--Reverse
g_classPath["UIIsland"] = "src.app.island.UIIsland"
g_classPath["UIIslandShop"] = "src.app.island.UIIslandShop"
g_classPath["UIReverse"] = "src.app.island.UIReverse"
g_classPath["UIReverseEnd"] = "src.app.island.UIReverseEnd"
g_classPath["UIReverseHurtReward"] = "src.app.island.UIReverseHurtReward"
g_classPath["UIReverseRank"] = "src.app.island.UIReverseRank"
g_classPath["UIReverseReward"] = "src.app.island.UIReverseReward"
g_classPath["UIReverseRule"] = "src.app.island.UIReverseRule"
g_classPath["UIReverseShop"] = "src.app.island.UIReverseShop"
g_classPath["UIMaze"] = "src.app.island.UIMaze"
g_classPath["UIMazeEnd"] = "src.app.island.UIMazeEnd"
g_classPath["UIMazeEvent"] = "src.app.island.UIMazeEvent"
g_classPath["UIMazeFight"] = "src.app.island.UIMazeFight"
g_classPath["UIMazeHp"] = "src.app.island.UIMazeHp"
g_classPath["UIMazeLine"] = "src.app.island.UIMazeLine"
g_classPath["UIMazeOpenBox"] = "src.app.island.UIMazeOpenBox"
g_classPath["UIMazeRank"] = "src.app.island.UIMazeRank"
g_classPath["UIMazeReward"] = "src.app.island.UIMazeReward"
g_classPath["UIMazeShop"] = "src.app.island.UIMazeShop"
g_classPath["UIMazeStore"] = "src.app.island.UIMazeStore"
g_classPath["UIMazeRiddles"] = "src.app.island.UIMazeRiddles"
g_classPath["UIMazeDivine"] = "src.app.island.UIMazeDivine"
g_classPath["UIMazeGet"] = "src.app.island.UIMazeGet"
g_classPath["UIThreeWays"] = "src.app.island.UIThreeWays"
g_classPath["UIThreeWaysBoss"] = "src.app.island.UIThreeWaysBoss"
g_classPath["UIThreeWaysChoose"] = "src.app.island.UIThreeWaysChoose"
g_classPath["UIThreeWaysFight"] = "src.app.island.UIThreeWaysFight"
g_classPath["UIThreeWaysReward"] = "src.app.island.UIThreeWaysReward"
g_classPath["UIThreeWaysSkill"] = "src.app.island.UIThreeWaysSkill"
g_classPath["UIThreeWaysStar"] = "src.app.island.UIThreeWaysStar"
g_classPath["UIThreeWaysWin"] = "src.app.island.UIThreeWaysWin"
g_classPath["UIThreeWaysLevelRank"] = "src.app.island.UIThreeWaysLevelRank"
g_classPath["UIThreeWaysShop"] = "src.app.island.UIThreeWaysShop"

--magic
g_classPath["UIMagic"] = "src.app.magic.UIMagic"
g_classPath["UIMagicShow"] = "src.app.magic.UIMagicShow"
g_classPath["UITipsMagic"] = "src.app.magic.UITipsMagic"
g_classPath["UIMagicSeal"] = 'src.app.magic.UIMagicSeal'
g_classPath["UIMagicChange"] = "src.app.magic.UIMagicChange"
g_classPath["UIMagicLevelUp"] = "src.app.magic.UIMagicLevelUp"
g_classPath["UIMagicActivate"] = "src.app.magic.UIMagicActivate"
g_classPath["UIMagicMagically"] = "src.app.magic.UIMagicMagically"
g_classPath["UIMagicSmelt"] = "src.app.magic.UIMagicSmelt"
g_classPath["UIMagicWish"] = "src.app.magic.UIMagicWish"
g_classPath["UIMagicWishFight"] = "src.app.magic.UIMagicWishFight"
g_classPath["UIMagicWishFightLose"] = "src.app.magic.UIMagicWishFightLose"
g_classPath["UIMagicWishFightStand"] = "src.app.magic.UIMagicWishFightStand"
g_classPath["UIMagicWishFightSure"] = "src.app.magic.UIMagicWishFightSure"
g_classPath["UIMagicWishFightWin"] = "src.app.magic.UIMagicWishFightWin"
g_classPath["UIMagicWishShop"] = "src.app.magic.UIMagicWishShop"
g_classPath["UIMagicWishMax"] = "src.app.magic.UIMagicWishMax"
g_classPath["UIMagicWishFightBox"] = "src.app.magic.UIMagicWishFightBox"
g_classPath["UITipsMagicWish"] = "src.app.magic.UITipsMagicWish"
--UISpace
g_classPath["UISpace"] = "src.app.space.UISpace"
g_classPath["UISpaceRename"] = "src.app.space.UISpaceRename"
g_classPath["UISpaceCode"] = "src.app.space.UISpaceCode"
g_classPath["UISpaceSetUp"] = "src.app.space.UISpaceSetUp"
g_classPath["UISpaceFigure"] = "src.app.space.UISpaceFigure"
g_classPath["UISpaceHeroMessage"] = "src.app.space.UISpaceHeroMessage"
g_classPath["UIHeroMessage"] = "src.app.space.UIHeroMessage"
g_classPath["UITipsHeadFrame"] = "src.app.tips.UITipsHeadFrame"
g_classPath["UISpaceBug"] = "src.app.space.UISpaceBug"
g_classPath["UISpaceCommunity"] = "src.app.space.UISpaceCommunity"
g_classPath["UISpaceLanguage"] = "src.app.space.UISpaceLanguage"
--video
g_classPath["UIVideoShareTips"] = "src.app.video.UIVideoShareTips"
--active
g_classPath["UIGold"] = "src.app.active.UIGold"
--Force
g_classPath["UIForceMain"] = "src.app.force.UIForceMain"
g_classPath["UIForce"] = "src.app.force.UIForce"
g_classPath["UIForcehigh"] = "src.app.force.UIForcehigh"
g_classPath["UIForceActivate"] = "src.app.force.UIForceActivate"
g_classPath["UIForceEquip"] = "src.app.force.UIForceEquip"
g_classPath["UIForceFightBox"] = "src.app.force.UIForceFightBox"
g_classPath["UIForceFightFatigue"] = "src.app.force.UIForceFightFatigue"
g_classPath["UIForceFightMain"] = "src.app.force.UIForceFightMain"
g_classPath["UIForceFightNow"] = "src.app.force.UIForceFightNow"
g_classPath["UIForceFightRank"] = "src.app.force.UIForceFightRank"
g_classPath["UIForceFightReward"] = "src.app.force.UIForceFightReward"
g_classPath["UIForceFightTask"] = "src.app.force.UIForceFightTask"
g_classPath["UIForceFightVideo"] = "src.app.force.UIForceFightVideo"
g_classPath["UIForceFightWin"] = "src.app.force.UIForceFightWin"
g_classPath["UIForceMosaic"] = "src.app.force.UIForceMosaic"
g_classPath["UIForcePreview"] = "src.app.force.UIForcePreview"
g_classPath["UIForceSet"] = "src.app.force.UIForceSet"
g_classPath["UIForceSynthetic"] = "src.app.force.UIForceSynthetic"
g_classPath["UIForceTips"] = "src.app.force.UIForceTips"
g_classPath["UIForceTipsAtt"] = "src.app.force.UIForceTipsAtt"
g_classPath["UIForceTipsCrystal"] = "src.app.force.UIForceTipsCrystal"
g_classPath["UIForceTipsSkill"] = "src.app.force.UIForceTipsSkill"
g_classPath["UIForceUnlock"] = "src.app.force.UIForceUnlock"
g_classPath["UIForceUp"] = "src.app.force.UIForceUp"
g_classPath["UITipsForce"] = "src.app.force.UITipsForce"
g_classPath["UITipsGems"] = "src.app.force.UITipsGems"

--acativity 活动
ActBase = reRequire("ActBase", "src.app.activity.ActBase")
AViewBase = reRequire("AViewBase", "src.app.activity.AViewBase")
g_classPath["UIActivityEight"] = "src.app.activity.UIActivityEight"
g_classPath["UIActivitySeven"] = "src.app.activity.UIActivitySeven"
g_classPath["UIActivityInvitePlayer"] = "src.app.activity.UIActivityInvitePlayer"
g_classPath["UIActivityNewEight"] = "src.app.activity.UIActivityNewEight"
g_classPath["UIActivityParty"] = "src.app.activity.UIActivityParty"
g_classPath["UIActivityNewParty"] = "src.app.activity.UIActivityNewParty"
g_classPath["UIActivityShop"] = "src.app.activity.UIActivityShop"
g_classPath["UIActivityTitle"] = "src.app.activity.UIActivityTitle"
g_classPath["UIActivityTitleGold"] = "src.app.activity.UIActivityTitleGold"
g_classPath["UIActivityTitleGoldRank"] = "src.app.activity.UIActivityTitleGoldRank"
g_classPath["UIActivityTitleGoldReward"] = "src.app.activity.UIActivityTitleGoldReward"
g_classPath["UIActivityTitleHang"] = "src.app.activity.UIActivityTitleHang"
g_classPath["UIActivityTitleHangElse"] = "src.app.activity.UIActivityTitleHangElse"
g_classPath["UIActivityTitleLv"] = "src.app.activity.UIActivityTitleLv"
g_classPath["UIActivityTitleRally"] = "src.app.activity.UIActivityTitleRally"
UIActivityTitleTrial = reRequire("UIActivityTitleTrial", "src.app.activity.UIActivityTitleTrial")
g_classPath["UIActivityVideo"] = "src.app.activity.UIActivityVideo"
g_classPath["UICityActivity"] = "src.app.activity.UICityActivity"
g_classPath["UICityTips"] = "src.app.activity.UICityTips"
g_classPath["UIWelfareTitle"] = "src.app.activity.UIWelfareTitle"
g_classPath["UIWelfareTitleSign"] = "src.app.activity.UIWelfareTitleSign"
g_classPath["UIActivityTitleRisk"] = "src.app.activity.UIActivityTitleRisk"
g_classPath["UIActivityTitleSpeed"] = "src.app.activity.UIActivityTitleSpeed"
g_classPath["UIActivityTitleMaze"] = "src.app.activity.UIActivityTitleMaze"
g_classPath["UIActivityTitleExp"] = "src.app.activity.UIActivityTitleExp"
g_classPath["UIWelfareSilverCard"] = "src.app.activity.UIWelfareSilverCard"
g_classPath["UIWelfareGoldCard"] = "src.app.activity.UIWelfareGoldCard"
g_classPath["UIActivityTitleCumRecharge"] = "src.app.activity.UIActivityTitleCumRecharge"
g_classPath["UIActivityTitleOrder"] = "src.app.activity.UIActivityTitleOrder"
g_classPath["UIWelfareFund"] = "src.app.activity.UIWelfareFund"
g_classPath["UIActivityFirst"] = "src.app.activity.UIActivityFirst"
g_classPath["UIActivityTip"] = "src.app.activity.UIActivityTip"
g_classPath["UIActivityBox"] = "src.app.activity.UIActivityBox"
g_classPath["UIActivityNote"] = "src.app.activity.UIActivityNote"
g_classPath["UIWelfareWeek"] = "src.app.activity.UIWelfareWeek"
g_classPath["UIActivityTitlePrefer"] = "src.app.activity.UIActivityTitlePrefer"
g_classPath["UIActivityTitleGif"] = "src.app.activity.UIActivityTitleGif"
g_classPath["UIActivityTitleGrow"] = "src.app.activity.UIActivityTitleGrow"
g_classPath["UIActivityPoten"] = "src.app.activity.UIActivityPoten"
g_classPath["UIActivityTitleHaoCum"] = "src.app.activity.UIActivityTitleHaoCum"
g_classPath["UIActivityTitleSign"] = "src.app.activity.UIActivityTitleSign"
UIActivityWind = reRequire("UIActivityWind", "src.app.activity.UIActivityWind")
g_classPath["UIActivityFirstBig"] = "src.app.activity.UIActivityFirstBig"
g_classPath["UIActivityFirstBigNew"] = "src.app.activity.UIActivityFirstBigNew"
g_classPath["UIActivityWork"] = "src.app.activity.UIActivityWork"
g_classPath["UIActivityTurntable"] = "src.app.activity.UIActivityTurntable"
UIWelfareOver = reRequire("UIWelfareOver", "src.app.activity.UIWelfareOver")
g_classPath["UIActivityNewYear"] = "src.app.activity.UIActivityNewYear"
g_classPath["UIActivityNewYearTip"] = "src.app.activity.UIActivityNewYearTip"
g_classPath["UIActivityGift"] = "src.app.activity.UIActivityGift"
g_classPath["UIActivityBackGift"] = "src.app.activity.UIActivityBackGift"
g_classPath["UIActivityBackOff"] = "src.app.activity.UIActivityBackOff"
g_classPath["UIActivityArtifactActivate"] = "src.app.activity.UIActivityArtifactActivate"
g_classPath["UIActivityLord"] = "src.app.activity.UIActivityLord"
g_classPath["UIActivityNewHero"] = "src.app.activity.UIActivityNewHero"
g_classPath["UIActivityWishHero"] = "src.app.activity.UIActivityWishHero"
g_classPath["UIActivityWishHeroSupreme"] = "src.app.activity.UIActivityWishHeroSupreme"
g_classPath["UIActivityHeroSelect"] = "src.app.activity.UIActivityHeroSelect"
g_classPath["UIActivityHeroReward"] = "src.app.activity.UIActivityHeroReward"
g_classPath["UIRemSkin"] = "src.app.activity.UIRemSkin"
g_classPath["UIRemSkinBuy"] = "src.app.activity.UIRemSkinBuy"
UIActivityLimit = reRequire("UIActivityLimit", "src.app.activity.UIActivityLimit")
g_classPath["UIActivityDragonBoat"] = "src.app.activity.UIActivityDragonBoat"
g_classPath["UIActivityCall"] = "src.app.activity.UIActivityCall"
g_classPath["UIActivityCallChoice"] = "src.app.activity.UIActivityCallChoice"
g_classPath["UIActivityCallReward"] = "src.app.activity.UIActivityCallReward"
g_classPath["UIActivityWar"] = "src.app.activity.UIActivityWar"
g_classPath["UIActivityWarBuy"] = "src.app.activity.UIActivityWarBuy"
g_classPath["UIActivityWarUp"] = "src.app.activity.UIActivityWarUp"
g_classPath["UIActivityLuxury"] = "src.app.activity.UIActivityLuxury"
g_classPath["UIActivityTitleFight"] = "src.app.activity.UIActivityTitleFight"
g_classPath["UIActivityTitleFightEnd"] = "src.app.activity.UIActivityTitleFightEnd"
g_classPath["UIActivityTitleFightHurt"] = "src.app.activity.UIActivityTitleFightHurt"
g_classPath["UIActivityTitleFighting"] = "src.app.activity.UIActivityTitleFighting"
g_classPath["UIActivityTitleFightRank"] = "src.app.activity.UIActivityTitleFightRank"
g_classPath["UIActivityTitleFightBox"] = "src.app.activity.UIActivityTitleFightBox"
g_classPath["UIActivityEggReward"] = "src.app.activity.UIActivityEggReward"
g_classPath["UIActivityEgg"] = "src.app.activity.UIActivityEgg"
g_classPath["UIActivityEggShow"] = "src.app.activity.UIActivityEggShow"
g_classPath["UIActivityDivine"] = "src.app.activity.UIActivityDivine"
g_classPath["UIActivityDivineReward"] = "src.app.activity.UIActivityDivineReward"
g_classPath["UIActivitySkin"] = "src.app.activity.UIActivitySkin"
g_classPath["UIActivitySupportGo"] = "src.app.activity.UIActivitySupportGo"
g_classPath["UIActivitySupportBuy"] = "src.app.activity.UIActivitySupportBuy"
g_classPath["UIActivitySupportFloor"] = "src.app.activity.UIActivitySupportFloor"
g_classPath["UISupportAgainReward"] = "src.app.activity.UISupportAgainReward"
g_classPath["UIActivitySupportOver"] = "src.app.activity.UIActivitySupportOver"
g_classPath["UIActivitySupportShop"] = "src.app.activity.UIActivitySupportShop"
g_classPath["UIActivitySupportPrizes"] = "src.app.activity.UIActivitySupportPrizes"
g_classPath["UIActivitySupportCard"] = "src.app.activity.UIActivitySupportCard"
g_classPath["UIActivitySupportMission"] = "src.app.activity.UIActivitySupportMission"
g_classPath["UIActivitySupportReward"] = "src.app.activity.UIActivitySupportReward"
UIFeedback = reRequire("UIFeedback", "src.app.activity.UIFeedback")
UIActivityExtra = reRequire("UIActivityExtra", "src.app.activity.UIActivityExtra")
g_classPath["UIActivityExtraCall"] = "src.app.activity.UIActivityExtraCall"
g_classPath["UIActivityWishGift"] = "src.app.activity.UIActivityWishGift"
g_classPath["UIActivityWish"] = "src.app.activity.UIActivityWish"
g_classPath["UIActivityWeeksCard"] = "src.app.activity.UIActivityWeeksCard"
g_classPath["UIActivityFund"] = "src.app.activity.UIActivityFund"
g_classPath["UIActivityFundReward"] = "src.app.activity.UIActivityFundReward"
g_classPath["UIActivityFundBuy"] = "src.app.activity.UIActivityFundBuy"
g_classPath["UIActivityHeroCollect"] = "src.app.activity.UIActivityHeroCollect"
g_classPath["UIActivityLifetime"] = "src.app.activity.UIActivityLifetime"
g_classPath["UIActivityUpGift"] = "src.app.activity.UIActivityUpGift"
g_classPath["UIActivityUpGiftNow"] = "src.app.activity.UIActivityUpGiftNow"
g_classPath["UIActivityUpGiftPreview"] = "src.app.activity.UIActivityUpGiftPreview"
g_classPath["UIActivityWindows"] = "src.app.activity.UIActivityWindows"
g_classPath["UIActivityTitlePrivilege"] = "src.app.activity.UIActivityTitlePrivilege"
g_classPath["UIActivityTitlePrivilegeCut"] = "src.app.activity.UIActivityTitlePrivilegeCut"
g_classPath["UIRemSkinBuyMore"] = "src.app.activity.UIRemSkinBuyMore"
g_classPath["UIActivityTitlePrivate"] = "src.app.activity.UIActivityTitlePrivate"
g_classPath["UIActivityTitlePrivateChoose"] = "src.app.activity.UIActivityTitlePrivateChoose"
g_classPath["UIActivityLottery"] = "src.app.activity.UIActivityLottery"
g_classPath["UIActivityCardFund"] = "src.app.activity.UIActivityCardFund"
g_classPath["UIActivityThousand"] = "src.app.activity.UIActivityThousand"
g_classPath["UIFiveStar"] = "src.app.activity.UIFiveStar"
g_classPath["UIActivityChaos"] = "src.app.activity.UIActivityChaos"
g_classPath["UIActivityChaosRank"] = "src.app.activity.UIActivityChaosRank"
g_classPath["UIActivityNewTen"] = "src.app.activity.UIActivityNewTen"
g_classPath["UIActivityNewWish"] = "src.app.activity.UIActivityNewWish"
g_classPath["UIActivityChessKing"] = "src.app.activity.UIActivityChessKing"
g_classPath["UIActivityChessKingList"] = "src.app.activity.UIActivityChessKingList"
g_classPath["UIActivityExchange"] = "src.app.activity.UIActivityExchange"
g_classPath["UIActivityDuelCard"] = "src.app.activity.UIActivityDuelCard"
g_classPath["UIProbability"] = "src.app.activity.UIProbability"
g_classPath["UIActivityHeroStar"] = "src.app.activity.UIActivityHeroStar"
g_classPath["UIActivityRelation"] = "src.app.activity.UIActivityRelation"

g_classPath["UIActivityHeroChange"] = "src.app.activity.UIActivityHeroChange"
g_classPath["UIActivityHeroChoose"] = "src.app.activity.UIActivityHeroChoose"
g_classPath["UIActivityHeroCost"] = "src.app.activity.UIActivityHeroCost"
g_classPath["UIActivityHeroinform"] = "src.app.activity.UIActivityHeroinform"

-- end


-- function initScene4Scripts()
g_classPath["UISvip"] = "src.app.activity.UISvip"
g_classPath["UIActivityLimiteSpecial"] = "src.app.activity.UIActivityLimiteSpecial"
g_classPath["UIWelfareOverNew"] = "src.app.activity.UIWelfareOverNew"
g_classPath["UIActivityArtifact"] = "src.app.activity.UIActivityArtifact"
g_classPath["UIActivityArtifactSelect"] = "src.app.activity.UIActivityArtifactSelect"
g_classPath["UIActivityArtifactGift"] = "src.app.activity.UIActivityArtifactGift"
g_classPath["UIActivityArtifactChoose"] = "src.app.activity.UIActivityArtifactChoose"
g_classPath["UIActivityArtifactGiftShow"] = "src.app.activity.UIActivityArtifactGiftShow"
g_classPath["UIActivityArtifactFight"] = "src.app.activity.UIActivityArtifactFight"
-- 充值
g_classPath["UIRechargeTitle"] = "src.app.activity.UIRechargeTitle" --视频
g_classPath["UIRechargeTitleShop"] = "src.app.activity.UIRechargeTitleShop"
g_classPath["UIVideo"] = "src.app.video.UIVideo"
g_classPath["UIVideoRecords"] = "src.app.video.UIVideoRecords"
g_classPath["UIVideoCollect"] = "src.app.video.UIVideoCollect"

--应援
g_classPath["UISupport"] = "src.app.support.UISupport"
g_classPath["UISupportDate"] = "src.app.support.UISupportDate"
g_classPath["UISupportGift"] = "src.app.support.UISupportGift"
g_classPath["UISupportGood"] = "src.app.support.UISupportGood"
g_classPath["UISupportLine"] = "src.app.support.UISupportLine"
g_classPath["UISupportMain"] = "src.app.support.UISupportMain"
g_classPath["UISupportOneKey"] = "src.app.support.UISupportOneKey"
g_classPath["UISupportSkill"] = "src.app.support.UISupportSkill"
g_classPath["UISupportUp"] = "src.app.support.UISupportUp"
g_classPath["UISupportLvUp"] = "src.app.support.UISupportLvUp"
g_classPath["UISupportImport"] = "src.app.support.UISupportImport"
g_classPath["UISupportFinish"] = "src.app.support.UISupportFinish"
g_classPath["UISupportPlotMain"] = "src.app.support.UISupportPlotMain"
g_classPath["UISupportOpen"] = "src.app.support.UISupportOpen"
g_classPath["UISupportFavor"] = "src.app.support.UISupportFavor"
g_classPath["UISupportFavorGift"] = "src.app.support.UISupportFavorGift"
g_classPath["UITipsSupportEquip"] = "src.app.support.UITipsSupportEquip"
g_classPath["UISupportEquipList"] = "src.app.support.UISupportEquipList"
g_classPath["UISupportElf"] = "src.app.support.UISupportElf"
g_classPath["UISupportEquipUp"] = "src.app.support.UISupportEquipUp"
g_classPath["UISupoortOpenSure"] = "src.app.support.UISupoortOpenSure"
g_classPath["UISupportTeamChange"] = "src.app.support.UISupportTeamChange"
--共鸣塔
g_classPath["UIResonance"] = "src.app.resonance.UIResonance"
g_classPath["UIResonanceSelect"] = "src.app.resonance.UIResonanceSelect"
UIResonanceUnloads = reRequire("UIResonanceUnloads", "src.app.resonance.UIResonanceUnloads")
g_classPath["UIResonanceSuccess"] = "src.app.resonance.UIResonanceSuccess"
g_classPath["UIResonanceBoost"] = "src.app.resonance.UIResonanceBoost"
g_classPath["UIResonanceIncrease"] = "src.app.resonance.UIResonanceIncrease"
g_classPath["UIResonanceHeroSelect"] = "src.app.resonance.UIResonanceHeroSelect"
g_classPath["UIResonanceShow"] = "src.app.resonance.UIResonanceShow"
g_classPath["UIResonanceEquip"] = "src.app.resonance.UIResonanceEquip"


g_classPath["UISeverFightMain"] = "src.app.martial.UISeverFightMain"
g_classPath["UIGuideDialogue"] = "src.app.guide.UIGuideDialogue"
g_classPath["UIGuide"] = "src.app.guide.UIGuide"
g_classPath["UIGuildTask"] = "src.app.guide.UIGuildTask"
g_classPath["UIWeakGuide"] = "src.app.guide.UIWeakGuide"
BubbleText = reRequire("BubbleText", "src.app.guide.BubbleText")
BubbleWeak = reRequire("BubbleWeak", "src.app.guide.BubbleWeak")

--组队赛
g_classPath["UIHeroRaceMain"] = "src.app.team.UIHeroRaceMain"
g_classPath["UIHeroRaceVideo"] = "src.app.team.UIHeroRaceVideo"
g_classPath["UIHeroRaceVideoList"] = "src.app.team.UIHeroRaceVideoList"
g_classPath["UIHeroRaceShop"] = "src.app.team.UIHeroRaceShop"
g_classPath["UIHeroRaceRankReward"] = "src.app.team.UIHeroRaceRankReward"
g_classPath["UIHeroRaceFightReward"] = "src.app.team.UIHeroRaceFightReward"
g_classPath["UIHeroRaceHall"] = "src.app.team.UIHeroRaceHall"
g_classPath["UIHeroRaceCreate"] = "src.app.team.UIHeroRaceCreate"
g_classPath["UIHeroRaceNameChange"] = "src.app.team.UIHeroRaceNameChange"
g_classPath["UIHeroRaceTerm"] = "src.app.team.UIHeroRaceTerm"
g_classPath["UIHeroRaceAdd"] = "src.app.team.UIHeroRaceAdd"
g_classPath["UIHeroRaceChoose"] = "src.app.team.UIHeroRaceChoose"
g_classPath["UIHeroRaceFight"] = "src.app.team.UIHeroRaceFight"
g_classPath["UIHeroRaceArray"] = "src.app.team.UIHeroRaceArray"
g_classPath["UIHeroRaceEnd"] = "src.app.team.UIHeroRaceEnd"

if GAME_NAME == "xiyou" then
    g_classPath["UIMyHeroSubdue"] = "src.app.hook.UIMyHeroSubdue"
    g_classPath["UITipsHelp"] = "src.app.hook.UITipsHelp"
    g_classPath["UIFastFightingPrivilege"] = "src.app.hook.UIFastFightingPrivilege"
    g_classPath["UIShopNewBuy"] = "src.app.shop.UIShopNewBuy"
    g_classPath["UIActivityOpenTitle"] = "src.app.activity.UIActivityOpenTitle"
    g_classPath["UICallShow"] = "src.app.call.UICallShow"
end
-- 争夺
g_classPath["UIContest"] = "src.app.contest.UIContest"
g_classPath["UIContestShop"] = "src.app.contest.UIContestShop"
g_classPath["UIContestStrategy"] = "src.app.contest.UIContestStrategy"
g_classPath["UIContestSchedule"] = "src.app.contest.UIContestSchedule"
g_classPath["UIContestAdventure"] = "src.app.contest.UIContestAdventure"
g_classPath["UIContestAchieve"] = "src.app.contest.UIContestAchieve"
g_classPath["UIContestCamp"] = "src.app.contest.UIContestCamp"
g_classPath["UIContestFight"] = "src.app.contest.UIContestFight"
g_classPath["UIContestVideo"] = "src.app.contest.UIContestVideo"
g_classPath["UIContestFightGuess"] = "src.app.contest.UIContestFightGuess"
g_classPath["UIContestGuessCost"] = "src.app.contest.UIContestGuessCost"
g_classPath["UIContestTip"] = "src.app.contest.UIContestTip"
g_classPath["UIContestGuess"] = "src.app.contest.UIContestGuess"

--宝物
g_classPath["UITreasure"] = "src.app.treasure.UITreasure"
g_classPath["UIBagSellTreasure"] = "src.app.bag.UIBagSellTreasure"
g_classPath["UITreasureChange"] = "src.app.treasure.UITreasureChange"
g_classPath["UITreasureChoose"] = "src.app.treasure.UITreasureChoose"
g_classPath["UITreasureList"] = "src.app.treasure.UITreasureList"
g_classPath["UITreasureSell"] = "src.app.treasure.UITreasureSell"
g_classPath["UITreasureShop"] = "src.app.treasure.UITreasureShop"
g_classPath["UITreasureWash"] = "src.app.treasure.UITreasureWash"
g_classPath["UITreasureFete"] = "src.app.treasure.UITreasureFete"
g_classPath["UIMyHeroTreasureAdd"] = "src.app.treasure.UIMyHeroTreasureAdd"
g_classPath["UIITreasureRecord"] = "src.app.treasure.UIITreasureRecord"
g_classPath["UIITreasureSuitName"] = "src.app.treasure.UIITreasureSuitName"
g_classPath["UITreasureMixChoose"] = "src.app.treasure.UITreasureMixChoose"
g_classPath["UIMyHeroTreasureChooseSuit"] = "src.app.myHero.UIMyHeroTreasureChooseSuit"
g_classPath["UIMyHeroTreasureList"] = "src.app.myHero.UIMyHeroTreasureList"
g_classPath["UIMyHeroTreasureRemind"] = "src.app.myHero.UIMyHeroTreasureRemind"
g_classPath["UIMyHeroTreasureRemindElse"] = "src.app.myHero.UIMyHeroTreasureRemindElse"
g_classPath["UIMyHeroTreasureSuit"] = "src.app.myHero.UIMyHeroTreasureSuit"
g_classPath["UIWar"] = "src.app.island.UIWar"
g_classPath["UIWarMain"] = "src.app.island.UIWarMain"
g_classPath["UIWarReward"] = "src.app.island.UIWarReward"
g_classPath["UIWarEnd"] = "src.app.island.UIWarEnd"
g_classPath["UIWarRank"] = "src.app.island.UIWarRank"
g_classPath["UIWarVideoList"] = "src.app.island.UIWarVideoList"
g_classPath["UIThreeStar"] = "src.app.island.UIThreeStar"
g_classPath["UITreasureFeteReward"] = "src.app.treasure.UITreasureFeteReward"
g_classPath["UIDuelKingdom"] = "src.app.island.UIDuelKingdom"
g_classPath["UIDuelKingdomRank"] = "src.app.island.UIDuelKingdomRank"
g_classPath["UIDuelKingdomReward"] = "src.app.island.UIDuelKingdomReward"
g_classPath["UIDuelKingdomShop"] = "src.app.island.UIDuelKingdomShop"
g_classPath["UIDuelKingdomFight"] = "src.app.island.UIDuelKingdomFight"
g_classPath["UIDuelKingdomHelp"] = "src.app.island.UIDuelKingdomHelp"
g_classPath["UIDuelKingdomDetail"] = "src.app.island.UIDuelKingdomDetail"
g_classPath["UIDuelKingdomChoose"] = "src.app.island.UIDuelKingdomChoose"
g_classPath["UIDuelKingdomWin"] = "src.app.island.UIDuelKingdomWin"
g_classPath["UIDuelKingLose"] = "src.app.island.UIDuelKingLose"
g_classPath["UIDuelKingWin"] = "src.app.island.UIDuelKingWin"
g_classPath["UIDuelKingdomTips"] = "src.app.island.UIDuelKingdomTips"
--全民竞技场
g_classPath["UIAllHeroFight"] = "src.app.allHero.UIAllHeroFight"
g_classPath["UIAllHeroFightLoading"] = "src.app.allHero.UIAllHeroFightLoading"
g_classPath["UIAllHeroList"] = "src.app.allHero.UIAllHeroList"
g_classPath["UIAllHeroLevel"] = "src.app.allHero.UIAllHeroLevel"
g_classPath["UIAllHeroReward"] = "src.app.allHero.UIAllHeroReward"
g_classPath["UIAllHeroRewardList"] = "src.app.allHero.UIAllHeroRewardList"
g_classPath["UIAllHeroWin"] = "src.app.allHero.UIAllHeroWin"
g_classPath["UIAllHeroFightNow"] = "src.app.allHero.UIAllHeroFightNow"
g_classPath["UIAllHeroMessage"] = "src.app.allHero.UIAllHeroMessage"
g_classPath["UIAllHeroVideo"] = "src.app.allHero.UIAllHeroVideo"
g_classPath["UIAllHeroVideoList"] = "src.app.allHero.UIAllHeroVideoList"
g_classPath["UIDownload"] = "src.utils.UIDownload"
g_classPath["UIDownloadReward"] = "src.utils.UIDownloadReward"

--图腾
g_classPath["UIRun"] = "src.app.card.UIRun"
g_classPath["UICardSelect"] = "src.app.card.UICardSelect"
g_classPath["UICardRaiseSell"] = "src.app.card.UICardRaiseSell"
g_classPath["UICardRaise"] = "src.app.card.UICardRaise"

--远征
g_classPath["UIExpedition"] = "src.app.expedition.UIExpedition"
g_classPath["UIExpedList"] = "src.app.expedition.UIExpedList"
g_classPath["UIExpedCity"] = "src.app.expedition.UIExpedCity"
g_classPath["UIExpedCardList"] = "src.app.expedition.UIExpedCardList"
g_classPath["UIExpedHeroList"] = "src.app.expedition.UIExpedHeroList"
g_classPath["UIExpedMonsterBox"] = "src.app.expedition.UIExpedMonsterBox"
g_classPath["UIExpedBoxReward"] = "src.app.expedition.UIExpedBoxReward"
g_classPath["UIExpedSelectHero"] = "src.app.expedition.UIExpedSelectHero"
g_classPath["UIExpedFight"] = "src.app.expedition.UIExpedFight"
g_classPath["UIExpedUseBuild"] = "src.app.expedition.UIExpedUseBuild"
g_classPath["UIExpedMonsterReward"] = "src.app.expedition.UIExpedMonsterReward"
g_classPath["UIExpedGuide"] = "src.app.expedition.UIExpedGuide"
g_classPath["UIExpedWin"] = "src.app.expedition.UIExpedWin"
AStar = reRequire("AStar", "src.app.expedition.AStar")

--决斗盘
g_classPath["UIDuelCard"] = "src.app.bag.UIDuelCard"
g_classPath["UIDuelCardChoose"] = "src.app.bag.UIDuelCardChoose"
g_classPath["UIDuelCardEvolution"] = "src.app.bag.UIDuelCardEvolution"
g_classPath["UIDuelCardIdentify"] = "src.app.bag.UIDuelCardIdentify"
g_classPath["UIDuelCardResolve"] = "src.app.bag.UIDuelCardResolve"
g_classPath["UIDuelCardSkill"] = "src.app.bag.UIDuelCardSkill"
g_classPath["UIDuelCardUpStar"] = "src.app.bag.UIDuelCardUpStar"
g_classPath["UIDuelDiskAtt"] = "src.app.bag.UIDuelDiskAtt"
g_classPath["UIDuelRecharge"] = "src.app.bag.UIDuelRecharge"
g_classPath["UIDuelCardIdentifyTime"] = "src.app.bag.UIDuelCardIdentifyTime"
g_classPath["UIDuelCardIdentifyOpen"] = "src.app.bag.UIDuelCardIdentifyOpen"
g_classPath["UIDuelCardIdentifySuc"] = "src.app.bag.UIDuelCardIdentifySuc"
g_classPath["UIDuelCardUpSuc"] = "src.app.bag.UIDuelCardUpSuc"
g_classPath["UIDuelDiskUpSuc"] = "src.app.bag.UIDuelDiskUpSuc"
g_classPath["UIBagSellDuelCard"] = "src.app.bag.UIBagSellDuelCard"
g_classPath["UIDuelCardSell"] = "src.app.bag.UIDuelCardSell"
-- end

g_classPath["UIChess"] = "src.app.chess.UIChess"
g_classPath["UIChessHero"] = "src.app.chess.UIChessHero"
g_classPath["UIChessHeroSure"] = "src.app.chess.UIChessHeroSure"
g_classPath["UIChessResultList"] = "src.app.chess.UIChessResultList"
g_classPath["UIChessReward"] = "src.app.chess.UIChessReward"
g_classPath["UIChessRank"] = "src.app.chess.UIChessRank"
g_classPath["UIActivityExtraChess"] = "src.app.chess.UIActivityExtraChess"
g_classPath["UIChessShop"] = "src.app.chess.UIChessShop"

g_classPath["UIBagHeroPiece"] = "src.app.bag.UIBagHeroPiece"

g_classPath["UIUpSuccess"] = "src.app.myHero.UIUpSuccess"
g_classPath["UIGo"] = "src.app.island.UIGo"

local path = string.format("%s/ErrorLog.lua", cc.FileUtils:getInstance():getWritablePath())
local fileUtils = cc.FileUtils:getInstance()

if fileUtils:isFileExist(path) then
    require "ErrorLog.lua"
    ErrorLog.count = g_TableSize(ErrorLog)
else
    local file = io.open(path, "a")
    local dateTime = os.date("%c")
    file:write("--" .. dateTime .. "\n")
    file:write("ErrorLog = {}\n")
    file:close()
    ErrorLog = { count = 0 }
end

function writeErrorLog(logStr)
    if logStr and not ErrorLog[logStr] then
        local dateTime = os.date("%c")
        ErrorLog.count = ErrorLog.count + 1
        ErrorLog[logStr] = dateTime
        local logTable = {}
        logTable[logStr] = dateTime
        local file = io.open(path, "a")
        file:write("\n--" .. dateTime .. "\n")
        file:write(string.format("ErrorLog = %s\n", tableToStr(logTable)))
        file:close()
    end
end

-- g_learn_id = 1032
