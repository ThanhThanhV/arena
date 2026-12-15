--公会榜
local UIGuildRank = class('UIGuildRank', UIBase)

function UIGuildRank:onInit()
    self.csbPath = 'res/ccs/UIGuildRank.csb'
    self:createNode()
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_26.png",self)
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self.Panel_hero = {}
    for i=1,3 do
        table.insert(self.Panel_hero, self.nodes['Panel_hero_'..i])
        g_seekWidgetByName(self.Panel_hero[i], 'Text_guild_name'):setString(g_getStrById(620))
    end
    self.nodes.Image_rank_my:hide()
    self.nodes.Text_rank_my:show()
    self.nodes.Text_rank_my:setString(g_getStrById(624))
    self.nodes.Text_guild_my_name_0:setString('')
    self.nodes.Text_fight_my:setString('')
    self.nodes.Text_guild_my_name:setString('')
    self.nodes.Text_no_guild:setString(g_getStrById(435))

    if type(self._args) ~= "table" then
        local reader = ranking_pb.MSG_RANKING_INFO_REQ()
        reader.rank = self._args
        NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_INFO_REQ, reader)
    else
        if #self._args.guildrank > 0 then
            self.nodes.Image_no_list:hide()
            for i,v in ipairs(self._args.guildrank) do
                local Panel_get_item = ListCell:create(self.nodes.Panel_guild_show, v, i, 6, handler(self,self.updateItem))
                self.nodes.ListView_guild_rank:pushBackCustomItem(Panel_get_item)
            end
            self:drawGuildList(self._args.guildrank)
        end
    end
end

function UIGuildRank:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_RANKING_INFO_RESP and reader.returncode == 0 then
        self.ranklist = reader.ranker
        if #self.ranklist > 0 then
            self.nodes.Image_no_list:hide()

            for i,v in ipairs(self.ranklist) do
                local Panel_get_item = ListCell:create(self.nodes.Panel_guild_show, v, i, 6, handler(self,self.updateItem))
                self.nodes.ListView_guild_rank:pushBackCustomItem(Panel_get_item)
            end
            self.nodes.ListView_guild_rank.posY = self.nodes.ListView_guild_rank:getInnerContainer():getPositionY() 

            --自己
            for i,v in ipairs(self.ranklist) do
                if v.factionid == GuildCache.myGuildData.id then
                    if i <= 3 then
                        self.nodes.Image_rank_my:show()
                        self.nodes.Image_rank_my:loadTexture('number_'..i..'.png', 1)
                        self.nodes.Text_rank_my:hide()
                    else
                        self.nodes.Image_rank_my:hide()
                        self.nodes.Text_rank_my:show()
                        self.nodes.Text_rank_my:setString(i)
                    end
                    self.nodes.Text_guild_my_name:setString(v.value)
                    self.nodes.Text_guild_my_name_0:setString(g_getStrById(418) .. g_name_decode(v.name))
                    self.nodes.Text_fight_my:setString(v.param2)
                    self.nodes.Text_no_guild:setString('')
                end

                --三甲
                if i <= #self.Panel_hero then
                    local Panel_hero = g_seekWidgetByName(self.Panel_hero[i], 'Panel_hero')
                    local Text_guild_name = g_seekWidgetByName(self.Panel_hero[i], 'Text_guild_name')
                    Panel_hero:removeAllChildren()
                    local effect = GameEffect.createEffect(self,0, g_Modelid(v.modelid), nil, nil, false, true)
                    effect:setScale(0.3)
                    effect:setPosition(cc.p(Panel_hero:getContentSize().width / 2, 0))
                    effect:setAnimation(0,"holdon",true)
                    effect:addTo(Panel_hero)
                    Text_guild_name:setString(g_name_decode(v.name))
                    self:addTouchEventListenerWithType(Panel_hero, function()
                        g_look_other_player({playerid = v.id})
                    end)
                end
            end
            -- g_createListViewItem(self,self.nodes.ListView_guild_rank,1,self.ranklist,self.nodes.Panel_guild_show,handler(self,self.updateItem),#self.ranklist,nil,nil,nil,nil)
        else
            self.nodes.Image_no_list:show()
        end
    end
end

function UIGuildRank:drawGuildList(data)

    for i,v in ipairs(data) do
        if v.guildid == GuildCache.myGuildData.id then
            if i <= 3 then
                self.nodes.Image_rank_my:show()
                self.nodes.Image_rank_my:loadTexture('number_'..i..'.png', 1)
                self.nodes.Text_rank_my:hide()
            else
                self.nodes.Image_rank_my:hide()
                self.nodes.Text_rank_my:show()
                self.nodes.Text_rank_my:setString(i)
            end
            self.nodes.Text_guild_my_name:setString(g_name_decode(v.name))
            self.nodes.Text_guild_my_name_0:setString(g_getStrById(418) .. g_name_decode(v.chairman.name))
            self.nodes.Text_fight_my:setString(v.power)
            self.nodes.Text_no_guild:setString('')
        end

        --三甲
        if i <= #self.Panel_hero then
            local Panel_hero = g_seekWidgetByName(self.Panel_hero[i], 'Panel_hero')
            local Text_guild_name = g_seekWidgetByName(self.Panel_hero[i], 'Text_guild_name')
            Panel_hero:removeAllChildren()
            local effect = GameEffect.createEffect(self,0, g_Modelid(v.chairman.modelid), nil, nil, false, true)
            effect:setScale(0.3)
            effect:setPosition(cc.p(Panel_hero:getContentSize().width / 2, 0))
            effect:setAnimation(0,"holdon",true)
            effect:addTo(Panel_hero)
            Text_guild_name:setString(g_name_decode(v.name))
            self:addTouchEventListenerWithType(Panel_hero, function()
                g_look_other_player({playerid = v.chairman.playerid,serverinstance = v.chairman.srvinfo.instance})
            end)
        end
    end





end

function UIGuildRank:update( ... )
    if self.nodes.ListView_guild_rank then
        local innerSize = self.nodes.ListView_guild_rank:getInnerContainerSize()
        local listviewSize = self.nodes.ListView_guild_rank:getContentSize()
        local posY = self.nodes.ListView_guild_rank:getInnerContainer():getPositionY()
        if posY ~= self.nodes.ListView_guild_rank.posY then
            for i,item in ipairs(self.nodes.ListView_guild_rank:getItems()) do
                local itemSize = item:getContentSize()
                local itemPosY = item:getPositionY()
                -- aa = bb +cc 
                if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
                    item:reload()
                else
                    item:unload()
                end
            end
            self.nodes.ListView_guild_rank.posY = self.nodes.ListView_guild_rank:getInnerContainer():getPositionY()
        end
    end
end

function UIGuildRank:updateItem(item)
    local Image_rank_all = g_seekWidgetByName(item, 'Image_rank_all')
    local Text_rank_all = g_seekWidgetByName(item, 'Text_rank_all')
    local Text_guild_all_name = g_seekWidgetByName(item, 'Text_guild_all_name')  --value
    local Text_master_all_name = g_seekWidgetByName(item, 'Text_master_all_name')  --name
    local Text_lv_all = g_seekWidgetByName(item, 'Text_lv_all')  --param
    local Text_member_all = g_seekWidgetByName(item, 'Text_member_all')  --params[2]/params[1]
    local Text_fight_all = g_seekWidgetByName(item, 'Text_fight_all')  --param2


    local Image_numbg = g_seekWidgetByName(item,"Image_1")
    g_loadRankImage(Image_numbg,item.index,self)
    if item.index <= 3 then
        Image_rank_all:show()
        Image_rank_all:loadTexture('number_'..item.index..'.png', 1)
        Text_rank_all:hide()
    else
        Image_rank_all:hide()
        Text_rank_all:show()
        Text_rank_all:setString(item.index)
    end
    
    if type(self._args) ~= "table" then
        Text_master_all_name:setString(g_getStrById(418) .. g_name_decode(item.data.name ))
        Text_master_all_name:setColor(cc.c3b(185,124,85))
        Text_guild_all_name:setString(g_name_decode(item.data.value) )
        Text_lv_all:setString(item.data.param )
        Text_fight_all:setString(item.data.param2 )
        Text_member_all:setString(item.data.params[2] ..'/'..item.data.params[1])
    else
        Text_guild_all_name:setString(string.format("(%s)%s", item.data.srvinfo.flag,g_name_decode(item.data.name)))
        Text_member_all:setString(item.data.member_count .. "/" .. g_tab("TAB_Guild",item.data.lv,"MemberLimit"))
        Text_master_all_name:setString(g_getStrById(418) .. g_name_decode(item.data.chairman.name ))
        Text_master_all_name:setColor(cc.c3b(185,124,85))
        Text_lv_all:setString(item.data.lv)
        Text_fight_all:setString(item.data.power)
    end
    -- print('item.data.id == GuildCache.myGuildData.id', item.data.id , GuildCache.myGuildData.id)
    
end

return UIGuildRank