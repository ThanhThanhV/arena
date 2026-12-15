local UIActivityHeroinform = class("UIActivityHeroinform",UIBase)

function UIActivityHeroinform:onInit()
	self.csbPath = "res/ccs/UIActivityHeroinform.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_sure_get")
	self.Button_sure_get = g_seekWidgetByName(self._root,"Button_sure_get",handler(self,self.sure)):show()
	self.Button_hero = g_seekWidgetByName(self._root,"Button_hero",handler(self,self.openMyHero))
	self.Button_hero.initPosX = self.Button_hero:getPositionX()
	self.heroData = self._args.heroData
	self.UnDevelop = self._args.UnDevelop
	
	self:onekeyUnEquip()
	self:initData()
	self:drawUI()
end

function UIActivityHeroinform:initData()
	self.learnskillData = {}
	self.learnskillData.sendcount = 0
	self.learnskillData.recvCount = 0
	self.learnskillData.award = {}
	self.soulholeData = {}
	self.soulholeData.sendcount = 0
	self.soulholeData.recvCount = 0
	self.soulholeData.award = {}
	self.data = {}
	dump(self.UnDevelop)
	local data = table.clone(g_tabSrc("TAB_ActivityHeroExchangeTip"))
	for i,v in ipairs(data) do
		if self.UnDevelop[i] == 0 then
			v.func = self.callfuncs[i]
			table.insert(self.data,v)
		end
	end
end
function UIActivityHeroinform:sure()
	g_closeDlgWithName("UIActivityHeroCost")
	if g_manager:find("UIActivityHeroChange") then
		g_manager:find("UIActivityHeroChange"):calCostItem(self.heroData)
		g_manager:find("UIActivityHeroChange"):DrawSelectHero(self._args.selectIndex,self.heroData)
	end
	self:close()
end

function UIActivityHeroinform:openMyHero()
	g_openDlgWithName("UIMyHero",DlgManager._ui,{
		uifrom = 'UIActivityHeroinform', 
		allDatas = {HeroCache.getHeroInfo(self.heroData.id)},
		heroData = HeroCache.getHeroInfo(self.heroData.id),
		aviewbase = self._args.aviewbase,
		selectRaceType = g_tab("TAB_Hero", HeroCache.getHeroInfo(self.heroData.id).configid, 'HeroRace')
	})
	g_closeActivityView()
	self:close()
end

function UIActivityHeroinform:drawUI()
	if #self.data > 0 then
		g_gray(self.Button_sure_get)
		self.nodes.Panel_no_use:hide()
	else
		g_disGray(self.Button_sure_get)
		self.Button_sure_get:show()
		self.nodes.Panel_no_use:show()
	end
	self.rich_Text_5 = self.rich_Text_5 or g_createRichLabelByCopy(self.nodes.Text_5,"")
	self.rich_Text_5:setString(g_getStrById(4460))
	self.rich_Text_5:setContentSize(self.nodes.Text_5:getContentSize().width, 0)
	self.rich_Text_5:ignoreContentAdaptWithSize(false)
	self.rich_Text_5:formatText()
	self.nodes.ListView_reward:stopAllActions()
	self.nodes.ListView_reward:removeAllChildren()
	local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_reward, -- 列表
        num = 1, --每行多少列
        datas = self.data, --所有数据
        item = self.nodes.Panel_list, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.data, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 15 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UIActivityHeroinform:updateItem(item)
	dump(item.index)
	local data = item.data
	local Text_title = g_seekWidgetByName(item,"Text_title")
	local Text_sure  = g_seekWidgetByName(item,"Text_sure")
	local Button_no = g_seekWidgetByName(item,"Button_no",handler(self,data.func.reFunc))
	local Text_no = g_seekWidgetByName(item,"Text_no")
	local Image_13 = g_seekWidgetByName(item,"Image_13")
	g_loadTextureByCode(Image_13,"res/icon/UIOpenSystem/open_system_icon_"..data.icon..".png",self)
	Text_no:setString(data.s_Desc)
	Text_title:setString(data.s_Func)
end

function UIActivityHeroinform:onekeyUnEquip()
	--等级重置
	local levelFunc = {
		reFunc = function ()
					g_openDlgWithName("UIMyHeroRebirth",DlgManager._border,{heroData = self.heroData})
				 end,
		message = msg_pb.MSGID_HERO_RESET_RESP,
		des = g_getStrById(1660),

	}
	--共鸣塔重置
	local ResonanceFunc = {
		reFunc = function()
			g_openDlgWithName('UIResonanceUnloads', nil, {heroid = self.heroData.id})
		end,
		message = msg_pb.MSGID_RESONATE_DEATTACH_RESP,
		des = g_getStrById(1660),
		hasAward = true,
	}
	--专属重置
	local exclusiveFunc = {
		reFunc = function()
			g_openDlgWithName("UIHeroUniqueSell",nil,{item = ExclusiveCache.getExclusive(self.heroData.exclusive_id), heroid = self.heroData.id})
		end,
		message = msg_pb.MSGID_EXCLUSIVE_RESOLVE_RESP,
		des = g_getStrById(1660)
	}
	--替身重置
	local standFunc = {
		reFunc = function()
			g_openDlgWithName("UIStandChange",nil,{heroData = self.heroData})
		end,
		message = msg_pb.MSGID_STAND_RESET_RESP,
		des = g_getStrById(1660)
	}
	--天赋重置
	local learnskillFunc = {
		reFunc = function()
				local learn_skill = {}
				for i,v in ipairs(g_tabSrc("TAB_LearnSkill")) do
					for _i,_v in ipairs(self.heroData.learn_skill) do
				        if v.SkillId == _v then
				        	self.learnskillData.sendcount = self.learnskillData.sendcount + 1
				        	table.insert(learn_skill,v)
				        end
				    end
			    end
			    local items = {}
			    local data = {}
			    for i,v in ipairs(learn_skill) do
			    	if not table.indexOf(items,v.u_Cost[1][1]) then
			    		local info = {}
			    		info.configid = v.u_Cost[1][1]
			    		info.count = v.u_Cost[1][2]
			    		table.insert(data,info)
			    		table.insert(items,v.u_Cost[1][1])
			    	else
			    		local index = table.indexOf(items,v.u_Cost[1][1])
			    		data[index].count = data[index].count + v.u_Cost[1][2]
			    	end
			    end
				g_openDlgWithName("UISureAgain"):setData(string.format( g_getStrById(802),data[1].configid,data[1].count ),function ()
			        if ItemCache.getItemCount(data[1].configid) < data[1].count then
			            g_showItemNotEnough(data[1].configid)
			        else
			        	for i,v in ipairs(self.heroData.learn_skill) do
			        		if v > 0 then
					            local reader = hero_pb.MSG_HERO_LEARN_FORGET_REQ()
					            reader.heroid = self.heroData.id
					            reader.index = i
					            NetWorkManager.sendMsg(msg_pb.MSGID_HERO_LEARN_FORGET_REQ,reader)
					        end
				        end
			        end
			    end,nil,1)
		    end,
	    message = nil,
	    des = g_getStrById(1660)
	}
	
	--装备一键卸下
	local equipFunc = {
		reFunc = function()
			local reader = hero_pb.MSG_HERO_AUTO_DETTACH_EQUIPMENT_REQ()
			reader.heroid = self.heroData.id
			NetWorkManager.sendMsg(msg_pb.MSGID_HERO_AUTO_DETTACH_EQUIPMENT_REQ,reader)	
		end,
		message = msg_pb.MSGID_HERO_AUTO_DETTACH_EQUIPMENT_RESP,
		des = g_getStrById(1660)
	}
	--宝具卸下
	local treasureFunc = {
		reFunc = function()
			for i,v in ipairs(self.heroData.treasure_hole) do
				if v > 0 then
					local reader = hero_pb.MSG_HERO_DETTACH_TREASURE_REQ()
					reader.heroid = self.heroData.id
					reader.index = i
					NetWorkManager.sendMsg(msg_pb.MSGID_HERO_DETTACH_TREASURE_REQ, reader)
				end
			end
		end,
		message = msg_pb.MSGID_HERO_DETTACH_TREASURE_RESP,
		des = g_getStrById(1660)
	}
	
	--印记卸下
	local  runeholeFunc = {
		reFunc = function()
				for i,v in ipairs(self.heroData.rune_hole) do
					if v > 0 then
						local reader = hero_pb.MSG_HERO_DETTACH_RUNE_REQ()
					    reader.heroid = self.heroData.id
						reader.index = i
					    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_DETTACH_RUNE_REQ,reader)
					end
				end
			end,
		message = msg_pb.MSGID_HERO_DETTACH_RUNE_RESP,
		des = g_getStrById(1660)
	}
	
	--塔罗牌卸下
	local totemFunc = {
		reFunc = function()
			local data = CardCache.getCard(self.heroData.totemid)
			local reader = totem_pb.MSG_TOTEM_DETTACH_REQ()
		    reader.configid = data.configid
		    reader.heroid = self.heroData.id
		    NetWorkManager.sendMsg(msg_pb.MSGID_TOTEM_DETTACH_REQ,reader)
		end,
		message = msg_pb.MSGID_TOTEM_DETTACH_RESP,
		des = g_getStrById(1660)
	}
	
	--附灵重置
	local soulholeFunc = {
		reFunc = function()
			local needCostData = {}
			local items = {}
			for i,v in ipairs(self.heroData.soul_hole) do
			    for _i,_v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
			        if _v.Level == v and _v.Position == i then
			        	if not table.indexOf(items,_v.u_Recast[1]) then
				            local data = {}
				            data.configid = _v.u_Recast[1]
				            data.count = _v.u_Recast[2]
				            table.insert(needCostData,data)
				            table.insert(items,_v.u_Recast[1])
				        else
				        	local index = table.indexOf(items,_v.u_Recast[1])
				    		needCostData[index].count = needCostData[index].count + _v.u_Recast[2]
				        end
			        end
			    end
			end
			dump(needCostData)
		    g_openDlgWithName("UISureAgain"):setData(string.format( g_getStrById(4229),needCostData[1].configid,needCostData[1].count ),function ()
		        if ItemCache.getItemCount(needCostData[1].configid) < needCostData[1].count then
		            g_showItemNotEnough(needCostData[1].configid)
		            return 
		        end
		        for i,v in ipairs(self.heroData.soul_hole) do
					if v > -1 then
						self.soulholeData.sendcount = self.soulholeData.sendcount + 1
						local reader = hero_pb.MSG_HERO_RESET_SOUL_REQ()
				        reader.heroid = self.heroData.id
				        reader.position = i
				        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_RESET_SOUL_REQ,reader)
				    end
			    end
		    end,nil,1,3)
			
		end,
		message = msg_pb.MSGID_HERO_RESET_SOUL_RESP,
		des = g_getStrById(1660),
		hasAward = true,
	}
	self.callfuncs = {
		levelFunc,
		ResonanceFunc,
		equipFunc,
		runeholeFunc,
		totemFunc,
		treasureFunc,
		exclusiveFunc,
		standFunc,
		learnskillFunc,
		soulholeFunc
	}
end

function UIActivityHeroinform:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_HERO_LEARN_FORGET_RESP and reader.returncode == 0 then
		self.learnskillData.recvCount = self.learnskillData.recvCount + 1
		for i,v in ipairs(reader.award) do
			table.insert(self.learnskillData.award,v)
		end
		if self.learnskillData and self.learnskillData.sendcount == self.learnskillData.recvCount then
			self.UnDevelop[9] = 1
			g_award(self.learnskillData)
			self:initData()
			self:drawUI()
		end
	elseif msgid == msg_pb.MSGID_HERO_RESET_SOUL_RESP and reader.returncode == 0 then
		self.soulholeData.recvCount = self.soulholeData.recvCount + 1
		for i,v in ipairs(reader.award) do
			table.insert(self.soulholeData.award,v)
		end
		if self.soulholeData and self.soulholeData.sendcount == self.soulholeData.recvCount then
			self.UnDevelop[10] = 1
			g_award(self.soulholeData)
			self:initData()
			self:drawUI()
		end
	else
		for i,v in ipairs(self.callfuncs) do
			if v.message and v.message == msgid and reader.returncode == 0 then
				self.UnDevelop[i] = 1
				self:initData()
				self:drawUI()
				g_showListTips(v.des)
				if v.hasAward then
					g_award(reader)
				end
				break
			end
		end
	end
end

return UIActivityHeroinform