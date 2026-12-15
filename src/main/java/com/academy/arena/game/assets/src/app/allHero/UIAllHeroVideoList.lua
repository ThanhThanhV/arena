local UIAllHeroVideoList = class('UIAllHeroVideoList', UIBase)

function UIAllHeroVideoList:onInit( ... )
    self.csbPath = "res/ccs/UIAllHeroVideoList.csb"
    self:createNode()
    self.data = self._args.data
    self.Panle_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    local data = CompetitionCache.groudFightlog[self.data.group]
    self.Panel_video = g_seekWidgetByName(self._root,"Panel_video")
    self.ListView_list = g_seekWidgetByName(self._root,"ListView_list")
    self.Text_server_my = g_seekWidgetByName(self._root,"Text_server_my")
    self.Text_server_enemy = g_seekWidgetByName(self._root,"Text_server_enemy")
    self.Text_num = g_seekWidgetByName(self._root,"Text_num"):show()
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_119.png",self)
    -- local da = 1
    -- for i,v in ipairs(CompetitionCache.fightlog) do
    --     print(i,v)
    -- end
    printLog(self.data)
    if data[1].ack.id == g_player.id   then
        self.Text_server_my:setString(string.format( g_getStrById(1220),data[1].ack.serverid,data[1].ack.name ))
        self.Text_server_enemy:setString(string.format( g_getStrById(1220),data[1].def.serverid,data[1].def.name ))
	elseif data[1].def.id == g_player.id then
        self.Text_server_my:setString(string.format( g_getStrById(1220),data[1].def.serverid,data[1].def.name ))
        self.Text_server_enemy:setString(string.format( g_getStrById(1220),data[1].ack.serverid,data[1].ack.name ))
	end
    local winCount = 0
    for i,v in ipairs(data) do
        if v.ack.id == g_player.id  then
            if v.result == 1 then
                winCount = winCount + 1
            end
        elseif v.def.id == g_player.id then
            if v.result == 0 then
                winCount = winCount + 1
            end
        end
    end
    self.Text_num:setString(winCount.."/"..#data)
    self.teamName = {
        2835,2836,2837,2837
    }
    self:stopAllActions()
    -- dump(data)
	self.nodes.ListView_list:removeAllChildren()
    local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_list, -- 列表
        num = 1, --每行多少列
        datas = data, --所有数据
        item = self.Panel_video, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #data, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 3 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UIAllHeroVideoList:updateItem(item)
    local data = item.data
    local Text_round_num = g_seekWidgetByName(item,"Text_round_num")
    Text_round_num:setString(data.round.."/"..data.maxround)
    local Text_fight_time = g_seekWidgetByName(item,"Text_fight_time")
    Text_fight_time:setString(os.date("%m-%d %H:%M", data.create_time))
    local Button_data = g_seekWidgetByName(item,"Button_data",handler(self,self.openNoteData))
    Button_data.data = data
    local Button_round = g_seekWidgetByName(item,"Button_round",handler(self,self.lookVideo))
    Button_round.data = data
    local Panel_line_show = g_seekWidgetByName(item,"Panel_line_show")
    local Panel_other_show = g_seekWidgetByName(item,"Panel_other_show")
    local Panel_my_help = g_seekWidgetByName(item,"Panel_my_help")
   
    local Panel_other_help = g_seekWidgetByName(item,"Panel_other_help")
    -- if data.ack.reliefer ~= 0 then
    --     local Panel_otherData =  CompetitionCache.getHero( data.def.line.relieferid,data.def.oldscore )
    --     local nitem = G_ItemAll:icon({configid = data.ack.line.relieferid,netData = Panel_otherData})
    --     Panel_otherData:addChild(nitem)
    -- end
    -- if data.def.reliefer ~= 0 then
    --     local my_helpData =  CompetitionCache.getHero( data.ack.line.relieferid,data.ack.oldscore )
    --     local nitem = G_ItemAll:icon({configid = data.ack.line.relieferid,netData = my_helpData})
    --     Panel_my_help:addChild(nitem)
    -- end
    if data.ack.id == g_player.id   then
        if data.ack.reliefer and data.ack.reliefer.configid ~= 0 then
            local heroData =  CompetitionCache.getHero( data.ack.reliefer.configid,data.ack.oldscore )
            local nitem = G_ItemAll:icon({configid = data.ack.reliefer.configid,netData = heroData})
            Panel_my_help:addChild(nitem)
    
            UIBase:addTouchEventListenerWithType(Panel_my_help,function()
                local reader = competition_pb.MSG_COMPETITION_HERO_REQ()
                reader.heroid = data.ack.reliefer.configid
                reader.score = data.ack.oldscore
                NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_HERO_REQ,reader)
            end)
        end
        if data.def.reliefer and data.def.reliefer.configid~= 0 then
            local heroData =  CompetitionCache.getHero( data.def.reliefer.configid,data.def.oldscore )
            local nitem = G_ItemAll:icon({configid = data.def.reliefer.configid,netData = heroData})
            Panel_other_help:addChild(nitem)
            UIBase:addTouchEventListenerWithType(Panel_other_help,function()
                local reader = competition_pb.MSG_COMPETITION_HERO_REQ()
                reader.heroid = data.def.reliefer.configid
                reader.score = data.def.oldscore
                NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_HERO_REQ,reader)
            end)
        end
		self:setPlayer(Panel_line_show, data.ack,item.index,"atk",data.result)
		self:setPlayer(Panel_other_show, data.def,item.index,"def",data.result)
		if data.result == 1 then
		    data.ack.result = 1
		else
            data.def.result = 0
		end
	elseif data.def.id == g_player.id then
		self:setPlayer(Panel_line_show, data.def,item.index,"def",data.result)
		self:setPlayer(Panel_other_show, data.ack,item.index,"atk",data.result)

        if data.ack.reliefer.configid~= 0 then
            local heroData =  CompetitionCache.getHero( data.ack.reliefer.configid,data.ack.oldscore )
            local nitem = G_ItemAll:icon({configid = data.ack.reliefer.configid,netData = heroData})
            Panel_other_help:addChild(nitem)
    
            UIBase:addTouchEventListenerWithType(Panel_other_help,function()
                local reader = competition_pb.MSG_COMPETITION_HERO_REQ()
                reader.heroid = data.ack.reliefer.configid
                reader.score = data.ack.oldscore
                NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_HERO_REQ,reader)
            end)
        end
        if data.def.reliefer.configid~= 0 then
            local heroData =  CompetitionCache.getHero( data.def.reliefer.configid,data.def.oldscore )
            local nitem = G_ItemAll:icon({configid = data.def.reliefer.configid,netData = heroData})
            Panel_my_help:addChild(nitem)
    
            UIBase:addTouchEventListenerWithType(Panel_my_help,function()
                dump(data.def.reliefer.configid)
                local reader = competition_pb.MSG_COMPETITION_HERO_REQ()
                reader.heroid = data.def.reliefer.configid
                reader.score = data.def.oldscore
                NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_HERO_REQ,reader)
            end)
        end
		if data.result == 1 then
            data.def.result = 1
		else
            data.ack.result = 0
		end
	end

    

    -- self:setPlayer(Panel_line_show,data.ack,item.index,"atk",data.result)
    -- self:setPlayer(Panel_other_show,data.def,item.index,"def",data.result)
end


function UIAllHeroVideoList:setPlayer(node,data,index,type,result)
    dump(data.line)
    local Text_player_name = g_seekWidgetByName(node,"Text_player_name")
    Text_player_name:setString( g_getStrById(self.teamName[data.line.index + 1]))
    local Image_result = g_seekWidgetByName(node,"Image_result")
    if type == "atk"  then
		if  result == 1 then
			Image_result:loadTexture("common_244.png",1)
		else
			Image_result:loadTexture("common_245.png",1)
		end
	elseif type == "def" then
		if  result == 1 then
            Image_result:loadTexture("common_245.png",1)
		else
			Image_result:loadTexture("common_244.png",1)
		end	
	end
    local Image_hero_line = {}
    for i = 1, 9 do
        local Image_hero = g_seekWidgetByName(node,"Panel_hero_line_"..i)

        table.insert( Image_hero_line, Image_hero )
    end
    local Text_power_num = g_seekWidgetByName(node,"Text_power_num")
    Text_power_num:setString(data.power)
    local team = data.line.index
    print(data.oldscore)
    for i,v in ipairs(data.line.heroid) do
        if v~= 0 then
            print(v,i,Image_hero_line[i])
            local heroData =  CompetitionCache.getHero( v,data.oldscore )
            local nitem = G_ItemAll:icon({configid = v,netData = heroData})
            Image_hero_line[i]:addChild(nitem)

            UIBase:addTouchEventListenerWithType(Image_hero_line[i],function()
                local reader = competition_pb.MSG_COMPETITION_HERO_REQ()
                reader.heroid = v
                reader.score = data.oldscore
                NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_HERO_REQ,reader)
            end)
        end
    end

    
end

function UIAllHeroVideoList:openNoteData( sender )
    local data = sender.data
    g_openDlgWithName("UIFightData",DlgManager._tips,{
        notes = data.node,
        leftName = data.ack.name,
        rightName = data.def.name,
        battleid = data.battleid,
        instance = data.instance,
        crossmsg = true,
        result = data.result
    })
end
function UIAllHeroVideoList:lookVideo( sender )
    local reader = player_pb.MSG_PLAYER_PLAY_BACK_REQ()
    reader.battleid = sender.data.battleid
    reader.instance = sender.data.instance
    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_BACK_REQ,reader)

    g_manager:find("UIAllHeroVideo"):close()
    self:close()

end

function UIAllHeroVideoList:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_COMPETITION_HERO_RESP then
        g_openDlgWithName("UIAllHeroMessage")
    end
end
return UIAllHeroVideoList