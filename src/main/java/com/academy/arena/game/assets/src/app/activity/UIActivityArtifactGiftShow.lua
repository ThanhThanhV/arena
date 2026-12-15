
local UIActivityArtifactGiftShow = class("UIActivityArtifactGiftShow", UIBase)

function UIActivityArtifactGiftShow:onInit()
	self.csbPath = "res/ccs/UIActivityEggShow.csb"
	self:createNode()

	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	self.data = self._args.data

	self.Image_list = g_seekWidgetByName(self._root,"Image_list")
	self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
	self.ListView_2 = g_seekWidgetByName(self._root,"ListView_2")
	self.Panel_list = g_seekWidgetByName(self._root,"Panel_list")
	self.Text_ListView2 = g_seekWidgetByName(self._root,"Text_ListView2")
        self:rule()

end

function UIActivityArtifactGiftShow:rule( ... )
	self.ListView_1:removeAllItems()
	local AllProp = {}
	local itemid
    self.choseItems = {}
    self.award = {}
    self.currBigAward = {}
	for i,v in ipairs(self.data.rule) do
        if v.ruletype == 9012 then
            self.currBigIndex = v.progress
        end
        
        if v.ruletype == 9005 and v.condition[3] == 1 then
            table.insert( self.choseItems,v )
        end
        if v.ruletype == 9005 and v.condition[3] == 0  then
            local award = table.clone(v)
            award.isBig = false
            table.insert( self.award,v )
        end
        
		-- if itemid ~= v.itemid or #AllProp == 0 then
		-- 	local data = {}
		-- 	itemid = v.itemid
		-- 	data.itemid = v.itemid
		-- 	data.itemnum = v.itemnum
		-- 	data.num = 1
		-- 	data.getnum = 0
		-- 	table.insert(AllProp,data)
		-- else
		-- 	for k,m in pairs(AllProp) do
		-- 		if m.itemid == v.itemid then
		-- 			m.num = m.num + 1
		-- 		end
		-- 	end
		-- end
	end
    if self.currBigIndex ~= 0 then
        for i,v in ipairs(self.choseItems) do
            if v.index == self.currBigIndex  then
                self.currBigAward = table.clone(v)
                self.currBigAward.isBig = true
            end
        end
    end
    if next( self.currBigAward) then
        table.insert( self.award, 1 ,self.currBigAward )
    end
	

	-- local Text_item = g_seekWidgetByName(self._root,"Text_item"):setString(g_getStrById(597))
	-- local Text_number = g_seekWidgetByName(self._root,"Text_number"):setString(g_getStrById(2017))
	for i,v in ipairs(self.award) do
		local item = self.Panel_list:clone()
		local Text_left = g_seekWidgetByName(item,"Text_left"):setString(string.format("%s*%s",g_tab("TAB_Item",v.award[1].configid,"s_Name"),v.award[1].count))
		local Text_right = g_seekWidgetByName(item,"Text_right"):setString(string.format("%s/%s",v.progress,1))
		self.ListView_1:pushBackCustomItem(item)
	end

	self.ListView_2:removeAllItems()
	-- local startYear = os.date("%y", self.EggData.starttime)
	-- local startMonth = os.date("%m", self.EggData.starttime)
	-- local startday = os.date("%d", self.EggData.starttime)
    -- local endYear = os.date("%y", self.EggData.endtime)
	-- local endMonth = os.date("%m", self.EggData.endtime)
	-- local endday = os.date("%d", self.EggData.endtime)
	-- local sta = "1、活动时间:%s年%s月%s日-%s月%s日24:00\n2、活动期间，通过参与【试炼挑战】挑战boss和扭蛋商城购买，可以获取【扭蛋活动】道具，每消耗100个【扭蛋活动】道具可以进行一次扭蛋。\n3、每轮可以选择一个终极大奖放入扭蛋池中，在抽到终极大奖前可以随意更换本轮终极大奖。\n4、单一轮次中，扭蛋20次后才有机会获取终极大奖，随后每次扭蛋都会提升获取终极大奖的概率，第35次必定获得终极大奖！\n5、活动期间，每日可以使用钻石6折兑换【扭蛋活动】道具3次，原价兑换5次\n6、当抽到终极大奖或抽取玩当前轮次奖励可选择进入下一轮\n7、【扭蛋活动】道具会在活动结束后失效，请尽快使用。"
	self.Text_List = string.split(self.data.des,"|")
	for i,v in ipairs(self.Text_List) do
		local Text_rule = self.Text_ListView2:clone()
		local context = v
		local calWidth = 0
		Text_rule , _ = g_createRichLabelByCopy(Text_rule,"#C(#40404B)"..context)
		Text_rule:setContentSize(self.ListView_2:getContentSize().width,0)
		Text_rule:ignoreContentAdaptWithSize(false)
		Text_rule:formatText()
		self.ListView_2:pushBackCustomItem(Text_rule)
	end
end

return UIActivityArtifactGiftShow