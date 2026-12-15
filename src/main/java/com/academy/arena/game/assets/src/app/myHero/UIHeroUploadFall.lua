local UIHeroUploadFall = class("UIHeroUploadFall",UIBase)

function UIHeroUploadFall:onInit()
	self.csbPath = "res/ccs/UIHeroUploadFall.csb"
	self:createNode()
	self.datalist = self._args.data
	local fallData = {}
	local countData = {}
	local numC = 0  --默认不勾选 
	local numB = self.datalist.count
	local selectNum = numC.."/"..numB
	countData.selectNum = selectNum
	countData.selectNumType = 0
	fallData.lv = "0"
	self.diamondUpload = 0
	self.Text_diamond = g_seekWidgetByName(self._root,"Text_diamond"):setString(self.diamondUpload)
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_fall = g_seekWidgetByName(self._root,"Button_fall",handler(self,self.heroFall))
  self.Panel_draw = g_seekWidgetByName(self._root,"Panel_draw")
  self.Panel_draw:setAnchorPoint(0,0.9)
  self.nodes.Text_hero_num:setString(string.format(g_getStrById(4534),self.datalist.count))
  local racenum = g_tab("TAB_Hero",self.datalist.configid,"HeroRace") + 32
  self.nodes.Image_race:loadTexture('common_'..racenum..'.png',1) 
  self.Text_fall = g_seekWidgetByName(self._root,"Panel_fall"):getChildren()[3]
  if self.ttfall then 
  self.ttfall:removeFromParent()
  end 
  self.ttfall = g_createRichLabelByCopy(self.Text_fall,string.format(g_getStrById(4535),0,g_tab("TAB_Hero",self.datalist.configid,"s_Name")))
  self.nodes.Text_name:setString(g_tab("TAB_Hero",self.datalist.configid,"s_Name"))
  self.Panel_shards = g_seekWidgetByName(self._root,"Panel_shards",handler(self,self.openSelect))
	self.Panel_shards.needRace = g_tab("TAB_Hero", self.datalist.configid, 'HeroRace') 
	self.Panel_shards.needStar = 5 
	self.Panel_shards.needNum  = self.datalist.count  
	self.Panel_shards.index = 1
	self.Panel_shards.heroData = {}
	self.Panel_shards.starUpNeedHeros = {}
	self.Panel_shards.starUpNeedHeros[1] = {}
      self.nodes.Panel_shards.item = G_ItemAll:icon({configid = self.datalist.configid,netData = countData})
      self.nodes.Panel_shards:addChild(self.nodes.Panel_shards.item)
      self.nodes.Panel_hero.item = G_ItemAll:icon({configid = self.datalist.configid,netData = fallData})
      self.nodes.Panel_hero:addChild(self.nodes.Panel_hero.item)
      local modelId = g_tab("TAB_Hero",self.datalist.configid,"u_SkillID")[1]
	  local effect = GameEffect.createEffect(self, 3, modelId, nil, nil, false, true)
	  effect:setScale(0.5)
	  effect:setAnimation(0,"holdon",true)
	  effect:addTo(self.Panel_draw)
	  effect:setOpacity(480)
end


function UIHeroUploadFall:drawStarHeroNum()
  if #self.Panel_shards.starUpNeedHeros[1] > 0 then
  else
      return
  end
  self.nodes.Panel_shards:removeAllChildren()
  self.nodes.Panel_hero:removeAllChildren()
    local countData = {}
	local numC = #self.Panel_shards.starUpNeedHeros[1]  
	local numB = self.datalist.count
	self.diamondUpload = numC*200
	local selectNum = numC.."/"..numB
	local fallData = {}
	fallData.lv = #self.Panel_shards.starUpNeedHeros[1] 
	countData.selectNum = selectNum
	countData.selectNumType = self.Panel_shards.starUpNeedHeros[1][1]
	local id = self.Panel_shards.starUpNeedHeros[1][1].configid or self.datalist.configid
	  self.nodes.Panel_shards.item = G_ItemAll:icon({configid = id,netData = countData})
	  self.nodes.Panel_shards:addChild(self.nodes.Panel_shards.item)
	  self.nodes.Panel_hero.item = G_ItemAll:icon({configid = self.datalist.configid,netData = fallData})
	  self.nodes.Panel_hero:addChild(self.nodes.Panel_hero.item)
	  self.Text_diamond:setString(self.diamondUpload)
    self.Text_fall:removeAllChildren()
    self.ttfall:removeFromParent()
    self.ttfall = g_createRichLabelByCopy(self.Text_fall,string.format(g_getStrById(4535),numC,g_tab("TAB_Hero",self.datalist.configid,"s_Name")))
end

function UIHeroUploadFall:setStarUpNeedHeros(datas)
  if #datas[1] > 0 then
	    self.Panel_shards.starUpNeedHeros  = datas
  else
      g_openTips(g_getStrById(1421))
  end
end

function UIHeroUploadFall:openSelect(sender)
   g_openDlgWithName("UIMyHeroUp",nil,{index = sender.index,needRace = sender.needRace,needStar = sender.needStar,needNum = sender.needNum,selectDatas = sender.starUpNeedHeros,heroData =sender.heroData,from = "UIHeroUploadFall"})
end


function UIHeroUploadFall:heroFall(sender)
	if #self.Panel_shards.starUpNeedHeros[1] == 0 then
         -- print("请先选择消耗道具")
         g_openTips(g_getStrById(1421))
         return
	end 
	if g_player.diamond >= self.diamondUpload then 
          
	else
	    g_showItemNotEnough(GameConst.IT_DIAMOND)
        return
	end 
    local reader = herosave_pb.MSG_HEROSAVE_TOBEBORN_REQ()
    local costitem = {}
    local configid = {}
    local v = {}
    v.configid = self.datalist.configid
    v.count = #self.Panel_shards.starUpNeedHeros[1]
    table.insert(configid,v)
    local costCount = 0
    local costItemid = self.Panel_shards.needRace + 10020
    local heroid = {}
    for i,v in ipairs(self.Panel_shards.starUpNeedHeros[1])do 
       if v._type == 0 then 
           costCount = costCount + 1
       else
       	   reader.heroid:append(v.id)
       end 
    end 
    if costCount == 0 then 
    else
        local costitem = reader.costitem:add()
        costitem.itemid = costItemid
        costitem.count = costCount
    end
    -- dump(self.Panel_shards.starUpNeedHeros)
    for i,v in ipairs(configid) do
    	local configid = reader.configid:add()
    	configid.configid = v.configid
    	configid.count = v.count
    end
    -- printLog(reader)
    NetWorkManager.sendMsg(msg_pb.MSGID_HEROSAVE_TOBEBORN_REQ,reader)
end

function UIHeroUploadFall:closeUI()

end

function UIHeroUploadFall:onMessage(msgId,reader)
  if msgId == msg_pb.MSGID_HEROSAVE_TOBEBORN_RESP and reader.returncode == 0 then 
       -- local data = {}
       -- data[1] = 1
       -- data[2] = self.datalist.configid
       -- g_award(reader,data)
       g_uiherouploadNum = 1
       g_uiherouploadReward = reader
       g_manager:find("UIHeroUpload"):activeRun(1,self.datalist.configid)
       if self.datalist.count == #self.Panel_shards.starUpNeedHeros[1] then 
          g_manager:find("UIHeroUpload"):stopActiveRun(self.datalist.configid)
       end 
       NetWorkManager.sendMsg(msg_pb.MSGID_HEROSAVE_GETINFO_REQ) 
       g_manager:find("UIHeroUpload"):updateDraw()
       g_closeDlgWithName("UIMyHeroUpload")
       g_closeDlgWithName("UIHeroUploadFall")
  end
end

return UIHeroUploadFall