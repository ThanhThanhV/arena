local UIHeroUpload = class("UIHeroUpload",UIBase)

function UIHeroUpload:onInit()
	self.csbPath = "res/ccs/UIHeroUpload.csb"
	self:createNode()
  g_uiherouploadNum = 0 --降世上传特效需要拨几次
  g_uiherouploadList = {} --降世上传英雄的数据列表
  g_uiherouploadReward = {}--降世上传获得的奖励列表
  self.Button_upload_1_x = self.nodes.Button_upload_1:getPositionX()
  self.nowUp = 0 --当前已经上传的英雄数量
  self.heromodelList = {} --已经上传的模型列表
  self.heroDataList = {}--已经上传的英灵列表
  self.timeAct = 1 --延迟几秒生成英灵
  self.giftType = false
  self.heroModelData = table.clone(g_tabSrc("TAB_HeroSoul")) --herosoul表数据
  self.headsBodys = table.clone(g_tabSrc("TAB_RoleModel"))--所有小人的模型data
  NetWorkManager.sendMsg(msg_pb.MSGID_HEROSAVE_GETINFO_REQ)   
  self.Button_achive = g_seekWidgetByName(self._root,"Button_achive",handler(self,self.achive))
  self.Image_upload_gift_lock = g_seekWidgetByName(self._root,"Image_upload_gift_lock"):hide()
  self.Text_upload_gift = g_seekWidgetByName(self._root,"Text_upload_gift"):hide()
  self.Panel_gift_effect = g_seekWidgetByName(self._root,"Panel_gift_effect",handler(self,self.gift)):hide()
  self.Panel_gift_effect:setPositionX(self.Panel_gift_effect:getPositionX()-50)
  self.Panel_gift_effect:setPositionY(self.Panel_gift_effect:getPositionY()-50)
  self.Text_upload_ranknum = g_seekWidgetByName(self._root,"Text_upload_ranknum")
  self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
  self.Button_ques = g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openHelp))
  self.Text_upload_num = g_seekWidgetByName(self.nodes.Panel_root1,"Text_upload_num")
  self.Button_upload_1 = g_seekWidgetByName(self._root,"Button_upload_1",handler(self,self.upload))
  self.Button_upload_2 = g_seekWidgetByName(self._root,"Button_upload_2",handler(self,self.heroCome))
  self.Button_upload_gift = g_seekWidgetByName(self._root,"Button_upload_gift",handler(self,self.gift)):hide()
  self.Panel_hero_effect = g_seekWidgetByName(self._root,"Panel_hero_effect"):setScale(0.4)
  self:updateDraw()
  self.nodes.Panel_hero_ground:setPosition(self.nodes.Panel_hero_ground:getPositionX(),self.nodes.Panel_hero_ground:getPositionY() - 100)
  self.heightNode = self.Panel_hero_effect:getContentSize().height
  self.widthNode = self.Panel_hero_effect:getContentSize().width / 2
  self.poHeightPositMax = self.nodes.Panel_hero_ground:getPositionY() + self.nodes.Panel_hero_ground:getContentSize().height / 2 
  self.poHeightPositMin =  self.nodes.Panel_hero_ground:getPositionY() - self.nodes.Panel_hero_ground:getContentSize().height / 2
  self.poWidthPositMax =  self.nodes.Panel_hero_ground:getPositionX() + self.nodes.Panel_hero_ground:getContentSize().width / 2 - self.widthNode
  self.poWidthPositMin =  self.nodes.Panel_hero_ground:getPositionX() - self.nodes.Panel_hero_ground:getContentSize().width / 2 + self.widthNode 
  -- self.centerPosit
  self.centerX = self.nodes.Panel_hero_ground:getPositionX()
  self.centerY = self.nodes.Panel_hero_ground:getPositionY()
  self.Image_hero_word = g_seekWidgetByName(self._root,"Image_hero_word"):setScale(2)
  self.Text_hero_word = g_seekWidgetByName(self._root,"Text_hero_word")
  self.nodes.Panel_effect:removeAllChildren()
  local effect = GameEffect.createEffect(self,4, 273, nil, nil, false, true)
  effect:setPosition(0,0)
  effect:setAnimation(0,"animation",true)
  effect:addTo(self.nodes.Panel_effect)
  self.heroCreateNum = 0 --游标
  self.heroNum = 0 -- 当前存在多少英灵

    self.activeRun(self)

    self.lvNumUp = (g_player.lv - g_tab("TAB_GlobleValue",10468,"Value")) / g_tab("TAB_GlobleValue",10469,"Value")
    local vipUp = 0
    for i,v in ipairs(g_tabSrc("TAB_Vip")) do
        if v.VIPType == 60007 and g_player.vipLv == v.param then
            vipUp = v.u_Configure[1]
            break
        end
    end
    self.lvNumUp = string.format("%d",self.lvNumUp + vipUp + g_tab("TAB_GlobleValue",10470,"Value"))
    self.Text_upload_num:setString(string.format(g_getStrById(4529), self.nowUp,self.lvNumUp))
end

function UIHeroUpload:achive( ... )
    g_openDlgWithName("UIHeroUploadAchivement",DlgManager._window,{num = self.soucenum,dataList = self.achiveList})
    
end

function UIHeroUpload:gifts( ... )
  -- body
end

function UIHeroUpload:closeUI(...)
  if g_uiherouploadNum > 0 then 
      g_uiherouploadNum = 0
      g_uiherouploadList = {}
      g_award(g_uiherouploadReward)
      g_uiherouploadReward = {}
  end
  self:close()
end

function UIHeroUpload:heroCome( ... )
   if g_uiherouploadNum > 0 then 
      g_uiherouploadNum = 0
      g_uiherouploadList = {}
      g_award(g_uiherouploadReward)
      g_uiherouploadReward = {}
   end
   g_openDlgWithName("UIMyHeroUpload",DlgManager._window,{data = self.heroDataList})
end

function UIHeroUpload:updateDraw( ... )
    if self.nowUp == 0 then -- 没有上传的英雄就居中
        self.Button_upload_2:hide()
        self.Button_upload_1:setPositionX(self.nodes.Panel_root1:getContentSize().width / 2)
        self.Text_upload_num:setPositionX(self.nodes.Panel_root1:getContentSize().width / 2)
    else
        self.Button_upload_2:show()
        self.Button_upload_1:setPositionX(self.Button_upload_1_x)
        self.Text_upload_num:setPositionX(self.Button_upload_1_x)
    end 
    self.Text_upload_num:setString(string.format(g_getStrById(4529), self.nowUp,self.lvNumUp))

end


function UIHeroUpload:upload(sender)
   if g_uiherouploadNum > 0 then 
      g_uiherouploadNum = 0
      g_uiherouploadList = {}
      g_award(g_uiherouploadReward)
      g_uiherouploadReward = {}
   end
   if self.nowUp >= tonumber(self.lvNumUp) then 
      g_openTips(g_getStrById(4781))
   else
      g_openDlgWithName("UIHeroUploadSelect",DlgManager._window,{lvNumUp = self.lvNumUp, nowUp = self.nowUp})
   end 
end

function UIHeroUpload:gift(sender)
    if self.giftType then 
       g_openTips(g_getStrById(4794))
       return
    end 
    local data = table.clone(g_tabSrc("TAB_HeroSoulReward"))
    local id = 0 
    for i,v in ipairs(data)do 
        if self.heroUpsouce >= v.u_Range[1] and self.heroUpsouce <= v.u_Range[2] then
           id = i
        end 
    end 
    local reader = herosave_pb.MSG_HEROSAVE_REWARD_REQ()
    reader.rewardid = id 
    NetWorkManager.sendMsg(msg_pb.MSGID_HEROSAVE_REWARD_REQ,reader)
end 

function UIHeroUpload:onMessage(msgId,reader)
   if msgId == msg_pb.MSGID_HEROSAVE_GETINFO_RESP and reader.returncode == 0 then
       if #reader.herosave.heroinfo > 0 then 
          local count = 0
          self.heroDataList = {}
          self.heromodelList = {}
          for i,v in ipairs(reader.herosave.heroinfo)do 
             count = count + v.count
             local listdata = {}
             listdata.configid = v.configid
             listdata.type = false
             table.insert(self.heromodelList,listdata)
             local data = {}
             data.configid = v.configid
             data.count = v.count
             table.insert(self.heroDataList,data)
          end 
          self.nowUp = count
          self.stopShow = false
      else
          self.nowUp = 0
          self:stopAct()
      end 

      self.showHero = true
      self:updateDraw()
      self.soucenum = reader.herosave.maxsouce
      self.heroUpsouce = reader.herosave.souce
      self.achiveList = reader.herosave.fir_reward
      if reader.herosave.souce == 0 then 
          self.Button_upload_gift:hide()

      else
          -- self.Button_upload_gift:show()
          self.Panel_gift_effect:show()
          self.Panel_gift_effect:removeAllChildren()
          local data = table.clone(g_tabSrc("TAB_HeroSoulReward"))
          local PicID = 0
          for i,v in ipairs(data)do 
              if self.heroUpsouce >= v.u_Range[1] and self.heroUpsouce <= v.u_Range[2] then
                 PicID = v.PicID
              end 
          end 
          self.Text_upload_gift:setString(string.format(g_getStrById(4528),PicID))
          -- if PicID == 1 then 
          --     self.Button_upload_gift:loadTextureNormal(g_getdecode('ui_heroupload_2.png'), 1)
          --     self.Button_upload_gift:loadTexturePressed(g_getdecode('ui_heroupload_2.png'), 1)
          -- else
          --     local num = PicID + 2
          --     self.Button_upload_gift:loadTextureNormal(g_getdecode('ui_heroupload_'..num..'.png'), 1)
          --     self.Button_upload_gift:loadTexturePressed(g_getdecode('ui_heroupload_'..num..'.png'), 1)
          -- end 
          local animation = "animation_"..PicID
          self.Text_upload_gift:show()
          local effect = GameEffect.createEffect(self,4, 281, nil, nil, false, false)
          effect:addTo(self.Panel_gift_effect)
          effect:setPositionX(effect:getPositionX()+50)
          effect:setPositionY(effect:getPositionY()+50)
          effect:setAnimation(0,animation,true)
      end 
      if reader.herosave.reward == 0 then
          -- self.Image_upload_gift_lock:hide()
          self.Text_upload_ranknum:setString(reader.herosave.souce)
          g_disGray(self.Button_upload_gift)
      else
          self.giftType = true
          g_gray(self.Button_upload_gift)
          self.Panel_gift_effect:removeAllChildren()
          self.Text_upload_ranknum:setString(reader.herosave.souce)
          -- self.Image_upload_gift_lock:show()
          self.Text_upload_gift:setString(g_getStrById(4789))
          self.Button_upload_gift:show()
          self.Text_upload_gift:show()
      end 
   elseif msgId == msg_pb.MSGID_HEROSAVE_REWARD_RESP and reader.returncode == 0 then
       g_award(reader)
       self.giftType = true
       g_gray(self.Button_upload_gift)
       self.Panel_gift_effect:removeAllChildren()
       local effect = GameEffect.createEffect(self,4, 290, nil, nil, false, false)
       effect:addTo(self.Panel_gift_effect)
       effect:setPositionX(effect:getPositionX()+50)
       effect:setPositionY(effect:getPositionY()+50)
       effect:setAnimation(0,"animation_2",false)
       self:delayFunc(function () 
            self.Panel_gift_effect:removeAllChildren()    
       end, 1)
       -- self.Image_upload_gift_lock:show()
       self.Button_upload_gift:show()
       self.Text_upload_gift:setString(g_getStrById(4789))
   end
end 

function UIHeroUpload:stopAct( ... )
    self.stopShow = true
end

function UIHeroUpload:circulate(sender)
     local data = g_uiherouploadList[g_uiherouploadNum]
     self:activeRun(sender,data)
end

function UIHeroUpload:stopActiveRun(sender)
  local name = "Panel_hero_effect_"..sender
  for i,v in ipairs(self.nodes.Panel_root1:getChildren()) do 
       if v:getName() == name then 
            v:hide()
       end 
  end 
end

function UIHeroUpload:activeRun(sender,reader)
    -- sender的三个状态  nil英灵挂机   0上传 1降世
    local modelCount = self.heroCreateNum + 1
    if modelCount > #self.heromodelList then 
       modelCount = 1
    end 
    if #self.heromodelList > 0 then 
      if self.heromodelList[modelCount].type and not sender then
         self.heroCreateNum = self.heroCreateNum + 1
         return
      end 
    elseif sender then 
    else
       return
    end 
    local modelStr = ""
    local modelConfigid = 0
    if reader then 
       modelConfigid = reader
    else
       modelConfigid = self.heromodelList[modelCount].configid
    end 
    for i,v in ipairs(self.heroModelData)do
       if v.HeroID == modelConfigid then 
          modelStr = v.s_Dialogue
       end 
    end 
    local modelId = g_tab("TAB_Hero",modelConfigid,"u_SkillID")[1]
    local activtime = 0
    if sender then 
       activtime = 0.3
    end 
    local hronumMax = g_tab("TAB_GlobleValue",10472,"Value")
    self:delayFunc(function () 
            if (self.heroNum < #self.heromodelList and #self.heromodelList > 0 and self.heroNum < hronumMax) or sender then 
            self.heroCreateNum = modelCount
            if not sender then 
               self.heromodelList[modelCount].type = true
            end 
            local Panel_hero_effect = self.Panel_hero_effect:clone()
            Panel_hero_effect:setName("Panel_hero_effect_"..modelConfigid)
            local Image_hero_word = self.Image_hero_word:clone()
            local Text_hero_word = self.Text_hero_word:clone()
            local effectHero = GameEffect.createEffect(self, 3, modelId, nil, nil, false, true)
            local effectFirst = GameEffect.createEffect(self,4, 274, nil, nil, false, false)
              if sender == 0 then 
                  effectHero:hide()
              end 
              effectFirst.effect:registerSpineEventHandler(function(frame)
                if string.find(frame.eventData.name,"hit") and sender == 0 then
                    effectHero:show()
                    if g_uiherouploadNum == 1 then 
                       g_uiherouploadNum = 0
                       self:delayFunc(function () 
                          g_award(g_uiherouploadReward)
                       end,0.5)
                    elseif g_uiherouploadNum > 1 then 
                       g_uiherouploadNum = g_uiherouploadNum - 1
                       local data = g_uiherouploadList[g_uiherouploadNum]
                       self:activeRun(sender,data)
                    end 
                end
                if string.find(frame.eventData.name,"hit2") and sender == 1 then
                   Image_hero_word:hide()
                   effectHero:hide()
                   if g_uiherouploadNum == 1 then 
                      g_uiherouploadNum = 0
                      self:delayFunc(function () 
                        g_award(g_uiherouploadReward)
                      end,0.5)
                   end 
                end
              end, 5)
            local type = math.random(1, 2)--从两边出现英灵，随机左右
            local yAny = 0
            local xAny = 0
            if sender and g_uiherouploadNum == 1 then 
                 yAny = self.centerY
                 xAny = self.centerX
            elseif sender and g_uiherouploadNum > 1 then 
                 xAny = math.random(self.poWidthPositMin + 50,self.poWidthPositMax - 50)
                 yAny = math.random(self.poHeightPositMin,self.poHeightPositMax)
                 effectFirst:setTimeScale(1.3)
            else
                 yAny = math.random(self.poHeightPositMin,self.poHeightPositMax)  
                 xAny = 0--初始生成位置  从屏幕两边生成   x坐标随机
                if type == 1 then  
                    xAny = self.nodes.Panel_hero_ground:getPositionX() + self.nodes.Panel_hero_ground:getContentSize().width / 2
                else
                    xAny = self.nodes.Panel_hero_ground:getPositionX() - self.nodes.Panel_hero_ground:getContentSize().width / 2
                end
            end 
            local time1 = 0  --生成后移动
            local time2 = 5  --停止说话时间
            local time3 = 0  --移动直到消失
            local time4 = 2  --等待说话时间
            local speed = 80 --速度
            local randomHero = false --判断英灵移动转向状态
            --相关效果
            Panel_hero_effect:setPosition(xAny,yAny)
            -- Panel_hero_effect:setAnchorPoint(-0.5,0)
            self.nodes.Panel_root1:addChild(Panel_hero_effect)
            if sender then 
                effectFirst:setScale(2)
                -- effectFirst:setPosition(effectFirst:getPositionX()+50,effectFirst:getPositionY()+120)
                -- effectFirst:setTimeScale(0.3)
                effectFirst:addTo(Panel_hero_effect)
                if sender == 0 then 
                    effectFirst:setAnimation(0,"animation2",false)
                else
                    effectFirst:setAnimation(0,"animation",false)
                end
            end
            if sender == 0 then 
               -- 小人会先站立后移动
                effectHero:setAnimation(0,"holdon",true)
            elseif sender == 1 then 
               -- 小人跟光一起消失
                effectHero:setAnimation(0,"holdon",true)
            else
                effectHero:setAnimation(0,"move",true)
            end 
            effectHero:addTo(Panel_hero_effect)
            -- effectHero:setOpacity(190)
            effectHero:setScale(0.8)
            Text_hero_word:setString(modelStr)
            Image_hero_word:addChild(Text_hero_word)
            Panel_hero_effect:addChild(Image_hero_word)
            Text_hero_word:setPosition(10,Image_hero_word:getContentSize().height/2 + 25)
            Text_hero_word:setAnchorPoint(0,0.5)
            Text_hero_word:setContentSize(Text_hero_word:getContentSize().width,Text_hero_word:getContentSize().height + 50)
            Image_hero_word:setContentSize(Image_hero_word:getContentSize().width,Image_hero_word:getContentSize().height + 50)
            Image_hero_word:setPosition(self.widthNode*3,self.heightNode*3)
            Image_hero_word:hide()
            --先把时间跟坐标算出来
            type = math.random(1, 2)
            local xAny1 = math.random(self.poWidthPositMin,self.poWidthPositMax)
            local yAny1 = math.random(self.poHeightPositMin,self.poHeightPositMax)
            local aP = {x = xAny , y = yAny }
            local bP = {x = xAny1 , y = yAny1 }
            local length = cc.pGetDistance(aP,bP)
            time1 = length / speed   --速度根据效果来调试
            local xAny2 = 0 
            if type == 1 then 
                xAny2 = self.nodes.Panel_hero_ground:getPositionX() - self.nodes.Panel_hero_ground:getContentSize().width / 2
            else
                xAny2 = self.nodes.Panel_hero_ground:getPositionX() + self.nodes.Panel_hero_ground:getContentSize().width / 2
            end
            local yAny2 = math.random(self.poHeightPositMin,self.poHeightPositMax)
            aP = {x = xAny , y = yAny }
            bP = {x = xAny2 , y = yAny2 }
            length = cc.pGetDistance(aP,bP)
            time3 = (length / speed) + 2 
            if xAny > xAny1 then 
              effectHero:setScaleX(-0.8)
              randomHero = true
            else
              effectHero:setScale(0.8)
            end 
            yAny = yAny1
            xAny = xAny1
            if sender then 
                local time = time1
                time1 = time1 + 3
                self:delayFunc(function () 
                   effectHero:setAnimation(0,"move",true)
                   local a = cc.MoveTo:create(time, cc.p(xAny1, yAny1))
                   Panel_hero_effect:runAction(a)
                end,3)
            else
                local a = cc.MoveTo:create(time1, cc.p(xAny1, yAny1))
                Panel_hero_effect:runAction(a)
            end 
            self:delayFunc(function () --站立说话
                effectHero:setAnimation(0,"holdon",true)
            end,time1)
            self:delayFunc(function () --站立说话
                type = math.random(1, 2)
                if type == 1 and sender ~= 1 then 
                   Image_hero_word:show()
                end 
            end,time1+time4)
            self:delayFunc(function () --继续移动后消失
                Image_hero_word:hide()
                effectHero:setAnimation(0,"move",true)
                if xAny > xAny2 then 
                  if randomHero then 
                  else
                    effectHero:setScaleX(-0.8)
                  end 
                else
                  effectHero:setScale(0.8)
                end  
                local a = cc.MoveTo:create(time3, cc.p(xAny2, yAny2))
                Panel_hero_effect:runAction(a)
            end,time1+time2+time4)
            if sender == 1 then 
            else
               -- self:addTouchEventListenerWithType(Panel_hero_effect,handler(self,self.touchHero))
            end
            self:delayFunc(function () --第一个活动直接打开的无法自己关闭
                Panel_hero_effect:removeAllChildren()
                if self.heromodelList[modelCount] and not sender then
                    self.heromodelList[modelCount].type = false
                end 
                self.heroNum = self.heroNum - 1
                self.showHero = true
            end,time1+time2+time3+time4)
            self.showHero = true
            self.heroNum = self.heroNum + 1
        else
            self.showHero = false
        end
    end,activtime)

end

function UIHeroUpload:touchHero( ... )
  if self.stopShow then 
    return
  end
  g_openDlgWithName("UIMyHeroUpload",DlgManager._window,{data = self.heroDataList})
end


function UIHeroUpload:openHelp( ... )
	--！等规则配好再替换
	g_openDlgWithName("UIRule",nil,{118})
end

function UIHeroUpload:update()
    if self.showHero then 
      if self.stopShow then 
         return
      end
      self.showHero = false
      self:delayFunc(function () --第一个活动直接打开的无法自己关闭
        if self.timeAct == 1 then 
          self.timeAct = 2
        end 
        self.activeRun(self)
      end,self.timeAct)--首次1秒出来一个
    end 
end

return UIHeroUpload