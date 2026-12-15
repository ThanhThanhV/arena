--公会Boss
local UIAdventureRebirthWin = class("UIAdventureRebirthWin", UIBase)

function UIAdventureRebirthWin:onInit()
	self.csbPath = 'res/ccs/UIAdventureRebirthWin.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
  self.battleData = self._args.battledata
	local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
    effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_2",false)
    effect:addTo(self.nodes.Panel_win_effect)

    -- self.nodes.Text_devotion_num:hide()
    -- self.nodes.Text_hurt_num:hide()
    self.nodes.Text_fight_fun:setString(string.format(g_getStrById(179), self._args.rightName))

    self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
    self:addTouchEventListenerWithType(self.nodes.Button_data, handler(self, self.notes))

   
    	local nowdamage = self._args.facbosshurt
    	-- self._args.award = {}
    	local rewards = self._args.award
    	self.nodes.Text_hurt_num:setString(nowdamage)
    	local challenge_award = self._args.challenge_award
      local award = {}
      for i,v in ipairs(challenge_award) do
          table.insert(award,v)
      end
      for i,v in ipairs(rewards) do
        table.insert(award,v)
      end
    	-- dump(rewards)
    	-- for k,v in pairs(rewards) do
    	-- 	table.insert(self._args.award, {configid = k, count = v})
    	-- end
    	self.nodes.Button_data:show()
    
    	-- self.nodes.Text_reward_tips:setString(g_getStrById(3856))
   	if self._args.award then
   		-- local aaa = {}
   		-- for i,v in ipairs(self._args.award) do
   		-- 	if not aaa[v.configid] then
   		-- 		aaa[v.configid] = 0
   		-- 	end
   		-- 	aaa[v.configid] = aaa[v.configid] + v.count
   		-- end
   		-- local bbb = {}
   		-- for k,v in pairs(aaa) do
   		-- 	table.insert(bbb, {configid = k, count = v})
   		-- end
   		g_centerDrawAward(award,self.nodes.ListView_reward,self.nodes.Panel_item)
   	end

    local rank = RebirthCache.getRank(self._args.boss_id)
    if not rank or rank == 0 then
      self.nodes.Text_devotion_num:setString(g_getStrById(624))
    else
      self.nodes.Text_devotion_num:setString(rank)
    end  
    self:drawUI()
end

function UIAdventureRebirthWin:onMessage(msgid,reader)
  if msgid == msg_pb.MSGID_REBORNBOSS_INFO_RESP and reader.returncode == 0 then
     local rank 
     for i,v in ipairs(reader.infoList) do
        if v.boss_id == self._args.boss_id then
          rank = v.rank
        end  
     end
      if not rank or rank == 0 then
        self.nodes.Text_devotion_num:setString(g_getStrById(624))
      else
        self.nodes.Text_devotion_num:setString(rank)
      end  
  
  end 
end

function UIAdventureRebirthWin:getVipHero()
    local mvpHeroConfigId = 0
    local mvpHeroLv = 0
    local mvpHeroStar = 0
    local mvpSkinid = 0
    local mvpId = 0
    local heroHurt = 0
    local totalDps = 0
    for i,v in ipairs(self.battleData.notes) do
        if v.position <= 9 and v.position > 0 then
            if v.hurt >= heroHurt then
                mvpHeroConfigId = v.configid
                mvpHeroLv = v.lv
                mvpHeroStar = v.star
                heroHurt = v.hurt
                mvpId = v.id
            end
            totalDps = totalDps + v.hurt
        end
    -- required uint32 id          = 1;    // 动态id(唯一id) 
    -- required uint32 configid    = 2;    // 配置ID
    -- optional int64  hurt        = 3;    // 伤害量
    -- optional int64  cure        = 4;    // 治疗量
    -- optional uint32 star        = 5;    // 星级
    -- optional uint32 advancelv   = 6;    // 进阶等级
    -- optional uint32 position    = 7;    // 位置   
    -- optional uint32 lv          = 8;    // 等级
    end 
    for i,v in ipairs(self.battleData.atk.warrior) do
        if v.id == mvpId then
            mvpSkinid = v.skinid
            break
        end
    end

    return {lv = mvpHeroLv,star = mvpHeroStar,configid = mvpHeroConfigId,skinid = mvpSkinid} ,totalDps,heroHurt
end

function UIAdventureRebirthWin:drawUI(level)
  

  local hero = self:getVipHero()
  self.Panel_hero:removeAllChildren()
  self.Panel_hero:addChild(G_ItemAll:icon({configid = hero.configid,netData = {star = hero.star, lv = hero.lv}}))
end

function UIAdventureRebirthWin:notes()
	g_openDlgWithName("UIFightData",DlgManager._tips,{notes = self._args.notes,leftName = self._args.leftName,rightName = self._args.rightName,battledata = self._args.battledata})
	-- self:close()
end

function UIAdventureRebirthWin:onExit()
  -- g_delayTrigger(3,function ()
      -- NetWorkManager.sendMsg(msg_pb.MSGID_REBORNBOSS_INFO_REQ)
    -- end)
end

return UIAdventureRebirthWin