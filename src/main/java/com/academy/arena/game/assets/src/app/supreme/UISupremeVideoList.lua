local UISupremeVideoList = class('UISupremeVideoList', UIBase)

function UISupremeVideoList:onInit( ... )
    self.csbPath = "res/ccs/UISupremeVideoList.csb"
    self:createNode()
    self.data = {}
    table.insert(self.data,self._args.data)
    -- dump(self.data[1].ack)
    -- self.data = self._args.data
    -- self.data = TopCompetitionCache.otherlog
    self.Panle_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    -- dump(self.data.ack)
    
    local data =  self.data
    self.Panel_video = g_seekWidgetByName(self._root,"Panel_video")
    self.ListView_list = g_seekWidgetByName(self._root,"ListView_list")
    self.Text_server_my = g_seekWidgetByName(self._root,"Text_server_my")
    self.Text_server_enemy = g_seekWidgetByName(self._root,"Text_server_enemy")
    self.Text_num = g_seekWidgetByName(self._root,"Text_num"):hide()
    -- dump(self.data[1].ack)
    if self.data[1].ack.id == g_player.id   then
        self.Text_server_my:setString(string.format( g_getStrById(1220),self.data[1].ack.serverid,self.data[1].ack.name ))
        self.Text_server_enemy:setString(string.format( g_getStrById(1220),self.data[1].def.serverid,self.data[1].def.name ))
    elseif self.data[1].def.id == g_player.id then
        self.Text_server_my:setString(string.format( g_getStrById(1220),self.data[1].def.serverid,self.data[1].def.name ))
        self.Text_server_enemy:setString(string.format( g_getStrById(1220),self.data[1].ack.serverid,self.data[1].ack.name ))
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
    self.ListView_list:removeAllChildren()
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_list, -- 列表
        num = 1, --每行多少列
        datas = self.data, --所有数据
        item = self.Panel_video, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.data, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 1 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UISupremeVideoList:updateItem(item)

    local data = item.data
    local Text_round_num = g_seekWidgetByName(item,"Text_round_num")
    Text_round_num:setString(data.round.."/"..data.maxround)
    local Text_fight_time = g_seekWidgetByName(item,"Text_fight_time")
    Text_fight_time:setString(os.date("%m-%d %H:%M", data.create_time))
    local Button_data = g_seekWidgetByName(item,"Button_data",handler(self,self.openNoteData)):hide()
    Button_data.data = data
    local Button_round = g_seekWidgetByName(item,"Button_round",handler(self,self.lookVideo))
    Button_round.data = data
    local Panel_line_show = g_seekWidgetByName(item,"Panel_line_show")
    local Panel_other_show = g_seekWidgetByName(item,"Panel_other_show")
    local Panel_my_help = g_seekWidgetByName(item,"Panel_my_help")
    local Panel_other_help = g_seekWidgetByName(item,"Panel_other_help")
    -- if data.ack.reliefer ~= 0 then
    --     local Panel_otherData = data.ack.reliefer 
    --     local nitem = G_ItemAll:icon({configid = Panel_otherData.configid,netData = Panel_otherData,reliefer = true})
    --     Panel_other_help:addChild(nitem)

    -- end
    -- if data.def.reliefer ~= 0 then
    --     local my_helpData =  data.def.reliefer
    --     local nitem1 = G_ItemAll:icon({configid = my_helpData.configid,netData = my_helpData,reliefer = true})
    --     Panel_my_help:addChild(nitem1)
    -- end
    if data.ack.id == g_player.id   then
        if data.ack.reliefer and data.ack.reliefer.configid ~= 0 then
            local heroData =  data.ack.reliefer
            local nitem = G_ItemAll:icon({configid = heroData.configid,netData = heroData,reliefer = true})
            Panel_my_help:addChild(nitem)
    
            UIBase:addTouchEventListenerWithType(Panel_my_help,function()
                g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = heroData,item = data.ack.item,totem = data.ack.totem})
            end)
        end
        -- dump(#data.def.reliefer)
        if data.def.reliefer and data.def.reliefer.configid ~= 0 then
            local heroData =  data.def.reliefer
            local nitem = G_ItemAll:icon({configid = data.def.reliefer.configid,netData = heroData,reliefer = true})
            Panel_other_help:addChild(nitem)
    
            UIBase:addTouchEventListenerWithType(Panel_other_help,function()
                g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = heroData,item = data.def.item,totem = data.def.totem})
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

        if data.ack.reliefer and data.ack.reliefer.configid ~= 0 then
            local heroData =  data.ack.reliefer
            local nitem = G_ItemAll:icon({configid = data.ack.reliefer.configid,netData = heroData})
            Panel_other_help:addChild(nitem)
    
            UIBase:addTouchEventListenerWithType(Panel_other_help,function()
               g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = heroData,item = data.ack.reliefer.item,totem = data.ack.reliefer.totem})
            end)
        end
        if data.def.reliefer and data.def.reliefer.configid~= 0 then
            local heroData = data.def.reliefer
            local nitem = G_ItemAll:icon({configid = data.def.reliefer.configid,netData = heroData})
            Panel_my_help:addChild(nitem)
    
            UIBase:addTouchEventListenerWithType(Panel_my_help,function()
               g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = heroData,item = data.def.reliefer.item,totem = data.def.reliefer.totem})
            end)
        end
        if data.result == 1 then
            data.def.result = 1
        else
            data.ack.result = 0
        end

    else
        self:setPlayer(Panel_line_show,data.ack,item.index,"atk",data.result)
        self:setPlayer(Panel_other_show,data.def,item.index,"def",data.result)
        self.Text_server_enemy:setString(string.format( g_getStrById(1220),self.data[1].def.serverid,self.data[1].def.name ))
        self.Text_server_my:setString(string.format( g_getStrById(1220),self.data[1].ack.serverid,self.data[1].ack.name ))
        if data.ack.reliefer and data.ack.reliefer.configid ~= 0 then
            local heroData =  data.ack.reliefer
            local nitem = G_ItemAll:icon({configid = data.ack.reliefer.configid,netData = heroData})
            Panel_my_help:addChild(nitem)
    
            UIBase:addTouchEventListenerWithType(Panel_my_help,function()
               g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = heroData,item = data.ack.reliefer.item})
            end)
        end
        if data.def.reliefer and data.def.reliefer.configid~= 0 then
            local heroData = data.def.reliefer
            local nitem = G_ItemAll:icon({configid = data.def.reliefer.configid,netData = heroData})
            Panel_other_help:addChild(nitem)
    
            UIBase:addTouchEventListenerWithType(Panel_other_help,function()
               g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = heroData,item = data.def.reliefer.item})
            end)
        end
        if data.result == 1 then
            data.def.result = 1
        else
            data.ack.result = 0
        end

    end

    

    
end


function UISupremeVideoList:setPlayer(node,data,index,type,result)
    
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
    for i,v in ipairs(data.line.heroid) do
        if v ~= 0 then
            for j,k in ipairs(data.herolist) do
                if k.id == v then
                     local nitem = G_ItemAll:icon({configid = k.configid,netData = k})
                    Image_hero_line[i]:removeAllChildren()
                    Image_hero_line[i]:addChild(nitem)
                    UIBase:addTouchEventListenerWithType(Image_hero_line[i],function()
                            g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = k,item = data.item})
                        end)
                end
            end

           
        end
    end


    
end

function UISupremeVideoList:openNoteData( sender )
    local data = sender.data
    g_openDlgWithName("UIFightData",DlgManager._tips,{
        notes = data.note,
        leftName = data.ack.name,
        rightName = data.def.name,
        battleid = data.battleid,
        instance = data.instance,
        crossmsg = true,
        result = data.result
    })
end

function UISupremeVideoList:lookVideo( sender )
    local reader = player_pb.MSG_PLAYER_PLAY_BACK_REQ()
    reader.battleid = sender.data.battleid
    reader.instance = sender.data.instance
    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_BACK_REQ,reader)

    g_closeDlgWithName('UISupremeVideo')
    g_closeDlgWithName('UISupremeVideos')
    self:close()

end

function UISupremeVideoList:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_COMPETITION_HERO_RESP then
        g_openDlgWithName("UIAllHeroMessage")
    end
end
return UISupremeVideoList