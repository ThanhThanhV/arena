local UIHookPassReward = class("UIHookPassReward",UIBase)
function UIHookPassReward:onInit()
	self.csbPath = "res/ccs/UIHookPassReward.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Image_hero = g_seekWidgetByName(self._root,"Image_hero")
	self.Image_title = g_seekWidgetByName(self._root,"Image_title")
	self.LoadingBar_1 = g_seekWidgetByName(self._root,"LoadingBar_1")
	self.Button_get = g_seekWidgetByName(self._root,"Button_get",handler(self,self.getReward))
	self.Panel_items = {}
	self.Image_gots = {}
	self.Text_pass = {}
	self.Image_light = {}
	for i=1,5 do
		local Panel_item = g_seekWidgetByName(self._root,"Panel_item_"..i)
		local Image_got = g_seekWidgetByName(self._root,"Image_got_"..i)
		local Text_pass = g_seekWidgetByName(self._root,"Text_pass_"..i)
		local Image_light = g_seekWidgetByName(self._root,"Image_light_"..i):hide()
		table.insert(self.Panel_items,Panel_item)
		table.insert(self.Image_gots,Image_got)
		table.insert(self.Text_pass,Text_pass)
		table.insert(self.Image_light,Image_light)
	end
	self:drawUI()
end

function UIHookPassReward:drawUI()
	local fristMax = g_tab("TAB_LevelPrice",#self.Panel_items,"StoryGroup")
	local secondMax = g_tab("TAB_LevelPrice",#self.Panel_items * 2,"StoryGroup")
    local data = {}
    local nextdata = {}
    for i,v in ipairs(g_tabSrc("TAB_Level")) do
    	if v.ExtraDropid ~= 0 and v.id <= fristMax then
    		table.insert(data,v) 
    	elseif v.ExtraDropid ~= 0 and v.id <= secondMax and v.id > fristMax then
    		table.insert(nextdata,v)
    	end
    end
    self.ExtraDrop = {}

    if fristMax > g_player.exta_award_levelid then
    	self.count = 0
    	for i,v in ipairs(g_tabSrc("TAB_Drop")) do
	        for _i,_v in ipairs(data) do
	        	if v.DropID == _v.ExtraDropid then
	        		table.insert(self.ExtraDrop,v)
	        	end
	        end
	    end
		self:setAward(data)
	else
		self.count = 5
		for i,v in ipairs(g_tabSrc("TAB_Drop")) do
        	for _i,_v in ipairs(nextdata) do
	        	if v.DropID == _v.ExtraDropid then
	        		table.insert(self.ExtraDrop,v)
	        	end
	        end
	    end
		self:setAward(nextdata)
    end
end

function UIHookPassReward:setAward(data)
	dump(self.ExtraDrop)
	local progress = {10,30,50,75,100}
	-- local progress = {15,50,90,120,150}
	dump(g_player.levelid)
	dump(g_player.exta_award_levelid)
	local lastLevel = 0
	local herosee = LocalData.getHeroBaseInfo(g_tab("TAB_Item",self.ExtraDrop[5].DropItemID,"HeroID"), g_tab("TAB_Item",self.ExtraDrop[5].DropItemID,"Star"))
	g_loadTextureByCode(self.Image_hero, 'res/icon/HeroMvp/heromvp_'..herosee.Icon..'.png',self)
	if self.count == 0 then
		g_loadTextureByCode(self.Image_title,"res/icon/UIHookPassReward/passreward_1.png",self)
	else
		g_loadTextureByCode(self.Image_title,"res/icon/UIHookPassReward/passreward_2.png",self)
	end
	self.LoadingBar_1:setPercent(0)
	for i,v in ipairs(data) do
		local Image_black = g_seekWidgetByName(self.Panel_items[i],"Image_black")
		local Image_item = g_seekWidgetByName(self.Panel_items[i],"Image_item")
		local Panel_effect = g_seekWidgetByName(self.Panel_items[i],"Panel_effect")
		local Image_item_bg = g_seekWidgetByName(self.Panel_items[i],"Image_item_bg")
		local StoryGroup = g_tab("TAB_LevelPrice",i + self.count,"StoryGroup")
		local Text_num = g_seekWidgetByName(self.Panel_items[i],"Text_num")
		self.Text_pass[i]:setString(string.format(g_getStrById(614),StoryGroup))
		if g_tab("TAB_Item",self.ExtraDrop[i].DropItemID,"ItemType") == 5001 then
			local moldeData = LocalData.getHeroBaseInfo(g_tab("TAB_Item",self.ExtraDrop[i].DropItemID,"HeroID"), g_tab("TAB_Item",self.ExtraDrop[i].DropItemID,"Star"))
			local Quality = moldeData.Quality or 1
		    Image_item_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
		    g_loadTextureByCode(Image_item,"res/icon/HeroHead/herohead_"..moldeData.Icon..".png",self)

		    Image_item.herodata = moldeData
		    self:addTouchEventListenerWithType(Image_item,handler(self,self.lookHero))
	    else
			Image_item_bg:loadTexture("quality_bg_" .. g_tab("TAB_Item",self.ExtraDrop[i].DropItemID,"Quality") .. ".png",1)
			g_showItemTips(Image_item,{configid = self.ExtraDrop[i].DropItemID})
	    	g_loadTextureByCode(Image_item,"res/icon/Item/item_"..g_tab("TAB_Item",self.ExtraDrop[i].DropItemID,"Icon")..".png",self)
	   	end
	   	Text_num:setString(self.ExtraDrop[i].MinDropNum)
	   	
	   	Panel_effect:removeAllChildren()
	   	if g_player.exta_award_levelid >= StoryGroup then
	   		Image_black:show()
	   		self.Image_gots[i]:show()
	   	elseif StoryGroup > g_player.levelid then
	   		Image_black:hide()
	   		self.Image_gots[i]:hide()
	   	else
	   		Image_black:hide()
	   		self.Image_gots[i]:hide()
	   		local Effect = GameEffect.createEffect(self,4,26,nil,nil,false,false)
		    Effect:addTo(Panel_effect)
		    Effect:setPosition(Panel_effect:getContentSize().width/2,Panel_effect:getContentSize().height/2)
		    Effect:setAnimation(0,"animation",true)
	   		
	   	end
        if g_player.levelid >= StoryGroup then
        	lastLevel = i
        	self.Image_light[i]:show()
        end
	end
	local oderValue = g_tab("TAB_LevelPrice",lastLevel + 1 + self.count,"StoryGroup")
	local nextValue = (g_tab("TAB_LevelPrice",lastLevel + self.count,"StoryGroup") or 0)
	local num
	if lastLevel ~= #data then
		local v1 = (progress[lastLevel + 1] - (progress[lastLevel] or 0))
		local v2 = oderValue - nextValue
		local v3 = (g_player.levelid - nextValue)
		dump(v3 * v1 / v2)
		num = (progress[lastLevel] or 0) + v3 * v1 / v2
	else
		num = progress[lastLevel]
	end
	self.LoadingBar_1:setPercent(num)
	if nextValue > g_player.exta_award_levelid then
		g_disGray(self.Button_get)
	else
		g_gray(self.Button_get)
	end
end

function UIHookPassReward:lookHero(sender)
	g_openDlgWithName("UIHandbook",DlgManager._tips,{single = true, selectRaceType = sender.herodata.HeroRace, starMod = sender.herodata, isHide = true, allDatas = {sender.herodata}})
end

function UIHookPassReward:getReward()
	NetWorkManager.sendMsg(msg_pb.MSGID_CHAPTER_EXTRAWARD_REQ)
end

function UIHookPassReward:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CHAPTER_EXTRAWARD_RESP then
		if reader.returncode == 0 then
			if g_player.exta_award_levelid >= g_tab("TAB_GlobleValue",10346,"Value") then
				self:close()
				return
			end
			self:drawUI()
		end
	end
end
return UIHookPassReward