local UIDuelKingdomHelp = class("UIDuelKingdomHelp",UIBase)

function UIDuelKingdomHelp:onInit()
	self.csbPath = "res/ccs/UIDuelKingdomHelp.csb"
	self:createNode()
	self.curLevel = self._args.curLevel
	self.curIndex = self._args.curIndex
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	g_seekWidgetByName(self._root,"Button_choose",handler(self,self.sure))
	self.btns = {}
	self.selectPage = 6
	self.selectHero = {}
	self.Hero = {}
	for i=1,6 do
		local Button = g_seekWidgetByName(self._root,"Button_"..i,handler(self,self.selectRace))
		Button.index = i
		Button.Image_be = g_seekWidgetByName(Button,"Image_be"):hide()
		table.insert(self.btns,Button)
	end
	self:selectRace({index = self.selectPage,Image_be = self.btns[self.selectPage].Image_be})

end

function UIDuelKingdomHelp:selectRace(sender)
	if DuelkingCache.duelking[self.curLevel].reliefer and DuelkingCache.duelking[self.curLevel].reliefer ~= 0 then
		g_gray(self.nodes.Button_choose)
	end
	if sender.index ~= self.selectPage then
		self.btns[self.selectPage].Image_be:hide()
		self.selectPage = sender.index
	end
	
	sender.Image_be:show()
	local data = {}
	if sender.index ~= 6 then
		for i,v in ipairs(g_tabSrc("TAB_DuelAssistance")) do
	        local heroItem = g_tab("TAB_Item",v.Heroid)

	        if heroItem.HeroRace == sender.index and v.Floorid == self.curLevel and not table.indexOf(ActBase.delayedConfigs, v.Heroid) then
	        	local hero = table.clone(v)
	        	if DuelkingCache.duelking[self.curLevel].reliefer and DuelkingCache.duelking[self.curLevel].reliefer == hero.Heroid then
	        		hero.reliefer = 1
	        	else
	        		hero.reliefer = 0
		        end
	        	hero.HeroRace = heroItem.HeroRace
	            table.insert( data,hero )
	        end
	    end
	    
	else
		for i,v in ipairs(g_tabSrc("TAB_DuelAssistance")) do
	        local heroItem = g_tab("TAB_Item",v.Heroid)
	        if  v.Floorid == self.curLevel and heroItem.HeroRace ~= 7 and not table.indexOf(ActBase.delayedConfigs, v.Heroid)  then
	        	local hero = table.clone(v)
	        	if DuelkingCache.duelking[self.curLevel].reliefer and DuelkingCache.duelking[self.curLevel].reliefer == hero.Heroid then
	        		hero.reliefer = 1
	        	else
	        		hero.reliefer = 0
		        end
	        	hero.HeroRace = heroItem.HeroRace
	            table.insert( data,hero )
	        end
	    end
	end
    local heroData = table.clone(data)
	table.sort(heroData,function (a,b)
		if a.HeroRace ~= b.HeroRace then
			if a.reliefer ~= b.reliefer then
				return a.reliefer > b.reliefer
			else
				return a.HeroRace > b.HeroRace
			end
			
		else
			return a.reliefer > b.reliefer
        end
    end)
    table.sort(heroData, function(a, b)
        return a.HeroStar > b.HeroStar
    end)

	local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_commodity, -- 列表
        num = 5, --每行多少列
        datas = heroData, --所有数据
        item = self.Panel_hero, -- 需要多次创建的控件
        updateFunc = handler(self,self.drawHero), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #data, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 25, -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    self.nodes.ListView_commodity:stopAllActions()
    self.nodes.ListView_commodity:removeAllChildren()
    g_createListViewItemNew(args)
end

function UIDuelKingdomHelp:sure()
	if not next(self.selectHero) or  not self.selectHero.data then
		g_showTipsById(3831)
		return
	end
	local reader = duelking_pb.MSG_DUELKING_RELIEFER_REQ()
	reader.floorid = self.curLevel
	reader.heroid = self.selectHero.data.Heroid
	NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_RELIEFER_REQ,reader)
end

function UIDuelKingdomHelp:drawHero(item)
	local Image_choose = g_seekWidgetByName(item,"Image_choose"):hide()
	local Panel_hero_icon = g_seekWidgetByName(item,"Panel_hero_icon")
	local data = item.data
	local Image_chose = g_seekWidgetByName(item,"Image_chose"):hide()
	if self.selectHero and self.selectHero.data and self.selectHero.data.Heroid == data.Heroid then
		if DuelkingCache.duelking[self.curLevel].reliefer == data.Heroid then
			Image_chose:show()
		else
			Image_choose:show()
		end
		self.selectHero.Image_choose = Image_choose
		self.index = item.index
	elseif DuelkingCache.duelking[self.curLevel].reliefer and DuelkingCache.duelking[self.curLevel].reliefer == data.Heroid then
		dump(data)
		Image_choose:hide()
		Image_chose:show()
		self.selectHero.data = data
		self.selectHero.Image_choose = Image_choose
		self.selectHero.index = item.index
		g_gray(self.nodes.Button_choose)
	end
    local hero = {}
    hero.configid = data.Heroid
    hero.star = data.HeroStar
    hero.lv = data.HeroLv
    item.heroData = hero
    local nitem = G_ItemAll:icon({configid = data.Heroid,netData = hero})
    Panel_hero_icon:addChild(nitem)
    Panel_hero_icon.Image_choose = Image_choose
    Panel_hero_icon.data = item.data
    Panel_hero_icon.index = item.index
    UIBase:addTouchEventListenerWithType(Panel_hero_icon,handler(self,self.lookHero))
end

function UIDuelKingdomHelp:lookHero(item)
	if DuelkingCache.duelking[self.curLevel].reliefer and DuelkingCache.duelking[self.curLevel].reliefer ~= 0 then
		return
	end
	if self.selectHero and self.selectHero.data and self.selectHero.data.Heroid ~= item.data.Heroid then
		if (self.selectPage == 6 or self.selectHero.data.HeroRace == item.data.HeroRace) then
			if self.nodes.ListView_commodity.cells[self.selectHero.index] ~= 'nil' then
				self.selectHero.Image_choose:hide()
			end
		end
	end
	self.selectHero.data = item.data
	self.selectHero.Image_choose = item.Image_choose
	self.selectHero.index = item.index
	item.Image_choose:show()

end

function UIDuelKingdomHelp:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_DUELKING_RELIEFER_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_LIST_REQ)
		self:close()
	end

end

return UIDuelKingdomHelp