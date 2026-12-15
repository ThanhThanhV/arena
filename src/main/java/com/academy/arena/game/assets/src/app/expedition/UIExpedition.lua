local UIExpedition = class("UIExpedition",UIBase)

function UIExpedition:onInit()
    self.csbPath = 'res/ccs/UIExpedition.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.openview))
    self:addTouchEventListenerWithType(self.nodes.Button_hero, handler(self, self.openview))
    self:addTouchEventListenerWithType(self.nodes.Button_box, handler(self, self.openview))
    self:addTouchEventListenerWithType(self.nodes.Button_menu, handler(self, self.openview))
    self:addTouchEventListenerWithType(self.nodes.Button_ques, handler(self, self.openview))
    self:addTouchEventListenerWithType(self.nodes.Button_location,handler(self,self.openview))
    self.levelid = self._args.levelid
    print('--地图id--', self.levelid)
    self.nodes.Text_city:setString(g_tab('TAB_ExpeditionLevel', self.levelid, 's_Name'))
    self.nodes.Panel_add:hide()

    local boxnum = 0
    for j,k in ipairs(g_tabSrc('TAB_ExpeditionTreasure')) do
        if k.Level == self._args.levelid then
            boxnum = boxnum + 1
        end
    end
    local progress = 0
    for i,level in ipairs(ExpeditionCache.level) do
        if level.levelid == self._args.levelid then
            progress = level.progress
        end
    end
    self.nodes.Text_box_num:setString(math.floor(progress/100*boxnum + 0.5)..'/'..boxnum)
    self.nodes.LoadingBar_box:setPercent(progress)
    self.boxnum = boxnum
    g_setDefaultLinetype(22)
    local reader = expedition_pb.MSG_EXPEDITION_ENTER_REQ()
    reader.levelid = self.levelid
    NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_ENTER_REQ, reader)
end

function UIExpedition:openview(sender)
    if sender == self.nodes.Button_hero then
        g_openDlgWithName('UIExpedHeroList')
    elseif sender == self.nodes.Button_back then
        local selectPage = self._args.selectPage
        self:close()
        if g_is_ios_check then
            -- g_openDlgWithName('UIStory',DlgManager._ui)
            g_openDlgWithName('UIExpedList',DlgManager._ui,{selectPage = selectPage})
        else
            g_openDlgWithName("UIHook",DlgManager._view)
            g_openDlgWithName("UIHookFunction",DlgManager._ui )
            g_openDlgWithName('UIExpedList',DlgManager._ui,{selectPage = selectPage})
        end
    elseif sender == self.nodes.Button_box then
        g_openDlgWithName('UIExpedMonsterBox')
    elseif sender == self.nodes.Button_menu then
        print(' ExpeditionCache.levelid',  ExpeditionCache.levelid)
        g_openDlgWithName('UIExpedCity',DlgManager._ui, {levelid = self.levelid})
    elseif sender == self.nodes.Button_ques then
        g_openDlgWithName("UIRule", nil, {87})
    elseif sender == self.nodes.Button_location then   
         self:lockBlockScreen(ExpeditionCache.stand)
    end
end

function UIExpedition:createBlockMap()
    self.extenddis = self.nodes.Panel_land:getContentSize().height
    self.tmx = cc.TMXTiledMap:create(g_getdecode('res/maps/'..g_tab('TAB_ExpeditionLevel', self.levelid, 'Map_c')..'.tmx'))
    self.round = self.tmx:getLayer('Round')
    self.pathfindingType = tonumber(self.tmx:getProperty('PathfindingType'))
    self.landeffect = tonumber(self.tmx:getObjectGroup('Obstruct'):getProperty('effect'))
    self.landid = {}
    if self.landeffect then
        for i,v in ipairs(string.split(self.tmx:getObjectGroup('Obstruct'):getProperty('land'), ',')) do
            self.landid[i] = tonumber(v)
        end
    end

    self.buildingEdges = self.nodes.Panel_build:clone()
    self.buildingEdges:setContentSize(self.round:getContentSize().width, self.round:getContentSize().height)
    self.buildingEdges:setAnchorPoint(cc.p(0, 0))
    self.buildingEdges:setPosition(cc.p(0, 0+self.extenddis / 2))
    self.nodes.ScrollView_1:addChild(self.buildingEdges)
   
    self.tmx:setPosition(cc.p(0,self.extenddis / 2))
    self.tmx:setAnchorPoint(cc.p(0, 0))
    self.nodes.ScrollView_1:addChild(self.tmx)
    
    self.buildingNodes = self.nodes.Panel_build:clone()
    self.buildingNodes:setContentSize(self.round:getContentSize().width, self.round:getContentSize().height)
    self.buildingNodes:setAnchorPoint(cc.p(0, 0))
    self.buildingNodes:setPosition(cc.p(0, 0+self.extenddis / 2))
    self.nodes.ScrollView_1:addChild(self.buildingNodes)
    self.nodes.ScrollView_1:getInnerContainer():setPosition(cc.p(0, 0))
    self.nodes.ScrollView_1:getInnerContainer():setContentSize(self.round:getContentSize().width, self.round:getContentSize().height + self.extenddis * 1.5)
    
    self.mapSize = self.tmx:getMapSize()
    self.objectGroups = self.tmx:getObjectGroups()
    self.blocks = {}
    self.blocknum = 0
    self.blockBuild = {}
    self.blockEdge = {}
    self.maps = {}
    for i,groups in ipairs(self.objectGroups) do
        for j,objt in ipairs(groups:getObjects()) do
            local blockid = tonumber(objt.name)
            local width = blockid % self.mapSize.width
            if width == 0 then
                width = self.mapSize.width
            end
            local height = math.ceil(blockid / self.mapSize.width)
            if not self.blocks[height] then
                self.blocks[height] = {}
                self.blockBuild[height] = {}
                self.maps[height] = {}
                self.blockEdge[height] = {}
            end
            if objt.type  then
                objt.type = tonumber(objt.type)
                objt.btype = g_tab('TAB_ExpeditionEvent', tonumber(objt.type), 'Type')
            else
                objt.btype = 0
            end
            objt.blockid = blockid
            self.blocks[height][width] = objt
            self.maps[height][width] = 1
            self.blocknum = self.blocknum + 1
            self:updateSingleBlock(blockid)
        end
    end

    print('出生 ExpeditionCache.stand:', ExpeditionCache.stand, self:getBlockRowsCols(ExpeditionCache.stand))
    local blockobject = self:getBlockObject(ExpeditionCache.stand)
    local standp = self:getCocosWolrdPos(ExpeditionCache.stand)
    standp.x = standp.x + self.nodes.Panel_land:getContentSize().width / 2
    standp.y = standp.y + 49
    self.role = GameEffect.createEffect(self,3,g_Modelid(g_player.modelid),nil,nil,false,true)
    self.role:setScaleX(0.33)
    self.role:setScaleY(0.33)
    self.role:setPosition(standp)
    self.role:setAnimation(0,"holdon",true)
    self.role:addTo(self.buildingNodes, 999)
    -- local titleMe = self.nodes.Image_title:clone()
    -- -- g_seekWidgetByName(self.buildingNodes,"Image_title"):show()
    -- titleMe:setPosition(cc.p(0, 450))
    -- titleMe:setScale(3)
    -- self.role.effect:addChild(titleMe)

    local Image_me = self.nodes.Image_me:clone()
    Image_me:setPosition(cc.p(0, 550))
    Image_me:setScale(3)
    self.role.effect.Image_me = Image_me
    self.role.effect:addChild(Image_me)

    local RoleEffect = GameEffect.createEffect(self,4,143,nil,nil,false,true)
    RoleEffect:setAnimation(0,"animation",true)
    RoleEffect:addTo(self.role.effect, -1)
    self:lockBlockScreen(ExpeditionCache.stand)

    self:countBufflist()
    self:openEventGuide()
end

function UIExpedition:lockBlockScreen(blockid)
    local width, height = self:getBlockRowsCols(blockid)
    --左边界
    local onescreenW = cc.Director:getInstance():getVisibleSize().width / self.nodes.Panel_land:getContentSize().width / 2
    -- if self.pathfindingType == 1 then
        local pros = 0
        if height % 2 == 1 then
            if width - 0.5 >= onescreenW then
                pros = width - 0.5 - onescreenW
            end
        else
            if width >= onescreenW then
                pros = width - onescreenW
            end
        end
        pros = math.min(pros, self.mapSize.width + 0.5 - onescreenW * 2) --右边界
        local percent = pros/(self.mapSize.width + 0.5)*100
        self.nodes.ScrollView_1:getInnerContainer():setPositionX(-percent * self.nodes.ScrollView_1:getInnerContainer():getContentSize().width/100)
    -- else
    -- end
    local onescreenH = cc.Director:getInstance():getVisibleSize().height / self.nodes.Panel_land:getContentSize().height / 2
    local pros = 0
    if height + 1 >= onescreenH then
        pros = height + 1 - onescreenH
    end
    if pros >= self.mapSize.height + 1 - onescreenH * 1.5 then --下边界
        pros = self.mapSize.height + 1 - onescreenH *1.5
    end
    local percent = pros/(self.mapSize.height + 1 - onescreenH * 1.5)*100
    local moveHeight = self.nodes.ScrollView_1:getInnerContainer():getContentSize().height - self.nodes.ScrollView_1:getContentSize().height
    self.nodes.ScrollView_1:getInnerContainer():setPositionY((percent - 100)/100 * moveHeight)
end

function UIExpedition:getCocosWolrdPos(blockid)
    local width, height = self:getBlockRowsCols(blockid)
    local tilewidth = 164
    local tileheight = 189
    local offsetx = 82
    local offsety = -48
    local x 
    if (self.pathfindingType == 1 and height%2 == 0) or (self.pathfindingType == 2 and height%2 == 0) then
        x = tilewidth * width - offsetx
    else
        x = tilewidth * width - tilewidth / 2 - offsetx
    end
    local y = tileheight * 0.75 * (self.mapSize.height - height) - offsety
    return cc.p(x, y)
end

function UIExpedition:updateSingleBlock(blockid)
    local blockobject = self:getBlockObject(blockid)
    local width, height = self:getBlockRowsCols(blockid)
    local building = self.blockBuild[height][width]
    if not building then
        building = self.nodes.Panel_land:clone()
        building:setAnchorPoint(cc.p(0, 0))
        building:setPosition(self:getCocosWolrdPos(blockid))
        self.blockBuild[height][width] = building
        self.buildingNodes:addChild(building)
        for i,v in ipairs(g_seekWidgetByName(building, 'Panel_land_touch'):getChildren()) do
            v.blockobject = blockobject
            v.blockid = blockid
            self:addTouchEventListenerWithType(v, handler(self, self.onBuildingEvents))
        end
        building:setZOrder(height * self.mapSize.width + width)

        local tile = self.round:getTileAt(cc.p(width - 1, height - 1))
        if tile then
            local edge = self.nodes.Image_prop:clone()
            edge:setAnchorPoint(cc.p(0, 0))
            edge:setScale(1)
            edge:setContentSize(164, 96)
            g_loadTextureByCode(edge, 'res/icon/UIExped/exped_base_'..self.levelid..'.png', self)
            local p = self:getCocosWolrdPos(blockid)
            p.y = p.y - self.nodes.Panel_land:getContentSize().height / 2 - 1
            edge:setPosition(p)
            self.blockEdge[height][width] = edge
            self.buildingEdges:addChild(edge)
        end
    end
    if self:getBlockCanmove(blockid) == 1 then
        self.maps[height][width] = 0
    else
        self.maps[height][width] = 1
    end
    local Panel_hero = g_seekWidgetByName(building, 'Panel_hero')
    Panel_hero:removeAllChildren()
    local Image_prop = g_seekWidgetByName(building, 'Image_prop')
    Image_prop:hide()
    local Image_title = g_seekWidgetByName(building, 'Image_title')
    Image_title:hide()
    local Panel_effect = g_seekWidgetByName(building, 'Panel_effect')
    Panel_effect:removeAllChildren()
    local blockdata = self:getBlockDatas(blockid)
    if blockdata then
        local subType = g_tab('TAB_ExpeditionEvent', blockobject.type, 'SubType')
        -- 治疗剂 医疗舱 路障 粮草  援军
        if blockobject.btype == 1 or blockobject.btype == 2 or blockobject.btype == 4 or blockobject.btype == 5 or blockobject.btype == 12 then
            if blockdata.opened == 1 then
                -- building:hide()
            else
                g_loadTextureByCode(Image_prop, 'res/icon/UIExped/exped_prop_'..blockobject.btype..'.png', self)
                Image_prop:show()
            end
        -- 宝箱
        elseif blockobject.btype == 11 then
            if blockdata.opened == 1 then
                -- building:hide()
            else
                -- local pic = g_tab("TAB_ExpeditionTreasure",openobject.blockid,"PicId")
                -- g_loadTextureByCode(Image_prop, 'res/icon/UIExped/exped_prop_'..pic..'.png', self)
                if subType == 1 then
                    g_loadTextureByCode(Image_prop, 'res/icon/UIExped/exped_prop_'..blockobject.btype..'.png', self)
                elseif subType == 3 then    
                    g_loadTextureByCode(Image_prop, 'res/icon/UIExped/exped_prop_'..blockobject.btype..'_2.png', self)
                else
                    g_loadTextureByCode(Image_prop, 'res/icon/UIExped/exped_prop_'..blockobject.btype..'_1.png', self)
                end
                Image_prop:show()
            end
        -- 路障机关
        elseif blockobject.btype == 3 then
            if blockdata.opened == 1 then
                g_loadTextureByCode(Image_prop, 'res/icon/UIExped/exped_prop_'..blockobject.btype..'_1.png', self)
            else
                g_loadTextureByCode(Image_prop, 'res/icon/UIExped/exped_prop_'..blockobject.btype..'.png', self)
            end
            Image_prop:show()
        -- 传送阵
        elseif blockobject.btype == 7 then
            if blockdata.opened == 1 then
                g_loadTextureByCode(Image_prop, 'res/icon/UIExped/exped_prop_'..blockobject.btype..'_'..subType..'.png', self)
                Image_prop:show()
            end
         -- 印记
        elseif blockobject.btype == 8 then
            if blockdata.opened == 1 then
            else
                local anikey = 2
                if subType == 2 then
                    anikey = 1
                end
                -- local treeEffect = GameEffect.createEffect(self,4,181,nil,nil,false,true)
                -- treeEffect:addTo(Panel_effect)
                -- treeEffect:setPosition(Panel_effect:getContentSize().width/2,0)
                -- treeEffect:setAnimation(0,"animation_"..anikey,true)
                g_loadTextureByCode(Image_prop, 'res/icon/UIExped/exped_prop_'..blockobject.btype..'_'..anikey..'.png',self)
                Image_prop:show()
            end
        -- 障碍
        elseif blockobject.btype == 10 then
            -- building:hide()
        -- 法阵
        elseif blockobject.btype == 6 then
            local proptimg
            if blockdata.opened == 1 then
                if subType == 1 then
                    proptimg = blockobject.btype .. '_1'
                else
                    proptimg = blockobject.btype .. '_21'
                end
            else
                if subType == 1 then
                    proptimg = blockobject.btype
                else
                    proptimg = blockobject.btype .. '_20'
                end
            end
            g_loadTextureByCode(Image_prop, 'res/icon/UIExped/exped_prop_'..proptimg..'.png', self)
            Image_prop:show()
        -- 普通怪物 陷阱怪物 复活怪物 路障怪物
        elseif blockobject.btype == 9 or blockobject.btype == 13 or blockobject.btype == 15 or blockobject.btype == 16 then
            if blockdata.opened == 1 then
                if blockdata.canpick == 1 then
                    g_loadTextureByCode(Image_prop, 'res/icon/UIExped/exped_prop_'..blockobject.btype..'_1.png', self)
                    Image_prop:show()
                else
                    -- building:hide()
                end
            else
                local monsterid = g_tab('TAB_ExpeditionEvent', blockobject.type, 'u_Param')[1]
                local u_Model = g_tab('TAB_ExpeditionMonster', monsterid, 'u_Model')
                local monsType = g_tab('TAB_ExpeditionMonster', monsterid, 'Type')
                if monsType == 2 or monsType == 4 or monsType == 5 then
                    local treeEffect = GameEffect.createEffect(self,2,g_tab('TAB_ExpeditionMonster', monsterid, 'ModelAdd'),nil,nil,false,true)
                    treeEffect:addTo(Panel_effect)
                    treeEffect:setScale(0.33)
                    treeEffect:setPosition(Panel_effect:getContentSize().width/2,0)
                    treeEffect:setAnimation(0,"animation",true)
                end
                local modelid = LocalData.getHeroBaseInfo(u_Model[1], u_Model[2])
                local treeEffect = GameEffect.createEffect(self,0,modelid.RoleShapesID,nil,nil,false,true)
                treeEffect:addTo(Panel_hero)
                treeEffect:setScale(0.33)
                treeEffect:setPosition(Panel_hero:getContentSize().width/2,Panel_hero:getContentSize().height/4)
                treeEffect:setAnimation(0,"holdon",true)
                local str = g_tab('TAB_ExpeditionMonster', monsterid, 's_ModelName')
                if str and str ~= "" and str ~= "0" then
                    g_loadTextureByCode(Image_title, 'res/icon/UIExped/exped_prop_'..g_tab('TAB_ExpeditionMonster', monsterid, 'ModelAdd')..'_1.png', self)
                    Image_title:show()
                    Image_title:setLocalZOrder(100)
                    
                        local Text_title = g_seekWidgetByName(Image_title,"Text_title")
                        Text_title:setString(g_tab('TAB_ExpeditionMonster', monsterid, 's_ModelName'))
                    -- end    
                end
            end
        -- 陷阱伏兵
        elseif blockobject.btype == 14 then
            if blockdata.opened == 1 then
                local hpper
                if blockdata.item and #blockdata.item > 0 then
                    hpper = 0
                    for i,v in ipairs(blockdata.item) do
                        if v.hpper ~= 0 then
                            hpper = v.hpper
                        end
                    end
                end
                if hpper == 0 then
                    -- building:hide()
                else
                    local monsterid = g_tab('TAB_ExpeditionEvent', blockobject.type, 'u_Param')[1]
                    local u_Model = g_tab('TAB_ExpeditionMonster', monsterid, 'u_Model')
                    local monsType = g_tab('TAB_ExpeditionMonster', monsterid, 'Type')
                    local str = g_tab('TAB_ExpeditionMonster', monsterid, 's_ModelName')
                    if str and str ~= "" and str ~= "0" then
                        g_loadTextureByCode(Image_title, 'res/icon/UIExped/exped_prop_'..g_tab('TAB_ExpeditionMonster', monsterid, 'ModelAdd')..'_1.png', self)
                        Image_title:show()
                        Image_title:setLocalZOrder(100)
                        -- if str and str ~= "" and str ~= "0" then
                            local Text_title = g_seekWidgetByName(Image_title,"Text_title")
                            Text_title:setString(g_tab('TAB_ExpeditionMonster', monsterid, 's_ModelName'))
                        -- end  
                    end
                    local modelid = LocalData.getHeroBaseInfo(u_Model[1], u_Model[2])
                    local treeEffect = GameEffect.createEffect(self,0,modelid.RoleShapesID,nil,nil,false,true)
                    treeEffect:addTo(Panel_hero)
                    treeEffect:setScale(0.33)
                    treeEffect:setPosition(Panel_hero:getContentSize().width/2,0)
                    treeEffect:setAnimation(0,"holdon",true)
                end
            else
                -- building:hide()
            end
        end
    else
        -- building:hide()
    end
    if table.indexOf(self.landid, blockid) then
        local treeEffect = GameEffect.createEffect(self,4,self.landeffect,nil,nil,false,true)
        treeEffect:addTo(Panel_hero)
        treeEffect:setPosition(Panel_hero:getContentSize().width/2,Panel_hero:getContentSize().height/2)
        treeEffect:setAnimation(0,"animation",true)
    end
end

function UIExpedition:onBuildingEvents(sender)
    print('--stand--', ExpeditionCache.stand, '--click--', sender.blockobject.blockid)
    print('--stand width height--', self:getBlockRowsCols(ExpeditionCache.stand))
    print('--click width height--', self:getBlockRowsCols(sender.blockobject.blockid))
    dump(sender.blockobject)
    self.csz = false
    if sender.blockobject.btype == 7 then
        self.csz = true
    end
    dump(self:getBlockDatas(sender.blockobject.blockid))
    local movepath
    local sw, sh = self:getBlockRowsCols(ExpeditionCache.stand)
    local ew, eh = self:getBlockRowsCols(sender.blockobject.blockid)
    local tile = self.round:getTileAt(cc.p(ew - 1, eh - 1))
    for i,v in ipairs({tile, self.blockBuild[eh][ew], self.blockEdge[eh][ew]}) do
        if not v.setpos then
            v.setpos = true
            -- v:setAnchorPoint(cc.p(0.5, 0.5))
            -- v:setPositionX(v:getPositionX() + v:getContentSize().width / 2)
            -- v:setPositionY(v:getPositionY() + v:getContentSize().height / 2)
        end
        local seq = cc.Sequence:create(
            cc.Spawn:create(
                cc.ScaleTo:create(0.01, 0.96),
                cc.MoveBy:create(0.01, cc.p(0, -4))
            ),
            cc.Spawn:create(
                cc.ScaleTo:create(0.1, 1.08),
                cc.MoveBy:create(0.1, cc.p(0, 8))
            ),
            cc.Spawn:create(
                cc.ScaleTo:create(0.05, 1),
                cc.MoveBy:create(0.05, cc.p(0, -4))
            )
        )
        v:runAction(seq)
    end
    if self.moving then
        return
    end
    if not tile then
        return
    end
    if sender.blockobject.btype == 10 then
        return g_showTipsById(3182)
    end
   
    local status = self.maps[eh][ew]
    print('--status--', status)
    self.openobject = nil
    self.standnode = nil
    self.clickblockobj = table.clone(sender.blockobject)
    self.clickblockdats = table.clone(self:getBlockDatas(sender.blockobject.blockid))
    self.maps[eh][ew] = 0  --临时可行，搜索后关闭
    
    AStar:init(self.maps, {row = sh, col = sw}, {row = eh, col = ew}, nil,nil, self.pathfindingType)
    movepath = AStar:searchPath()
    self.maps[eh][ew] = status

    local reverseTable = function (tab)
        local temp = {}
        for i=1,#tab do
            local key = #tab
            temp[i] = table.remove(tab)
        end
        return temp
    end

    if movepath and #movepath > 0 then
        movepath = reverseTable(movepath)
        table.remove(movepath, 1)
        local movebreak
        local nu = 0
        for i,v in ipairs(movepath) do
            local blockid = (v.row - 1) * self.mapSize.width + v.col
            local blockdata = self:getBlockDatas(blockid)
            local blockobje = self:getBlockObject(blockid)
            if blockobje.btype == 7 then
                nu = nu+ 1
            end
        end
        if nu ~= 0 then
            if self.csz and nu == 1 then
            else
                if self.levelid == 15 then
                    return g_showTipsById(3182)
                end 
            end    
           
        end
        self.csz = false
        for i,v in ipairs(movepath) do
            local blockid = (v.row - 1) * self.mapSize.width + v.col
            local blockdata = self:getBlockDatas(blockid)
            local blockobje = self:getBlockObject(blockid)
           
            if blockdata and blockdata.opened == 0 and blockobje.btype == 8 then --路过印记
                for j=i + 1,#movepath do
                    table.remove(movepath)
                end
                movebreak = true
                self.clickblockobj = table.clone(blockobje)
                self.clickblockdats = table.clone(blockdata)
                break
            end
        end
        if status == 1 and not movebreak then
            self.openobject = table.clone(sender.blockobject)
            self.opendatas = table.clone(self:getBlockDatas(sender.blockobject.blockid))
            table.remove(movepath)
        end
        if #movepath > 0 then
            self.standnode = movepath[#movepath]
        end
        print('--movepath--')
        dump(movepath)
        self.moving = true
        if #movepath > 0 then
            self.movepath = movepath
            self.nowstand = ExpeditionCache.stand
            self:roleMoveBetweenBlock()
        else
            self:standAndOpenBlock()
        end
    else
        local movestatus = self:getBlockCanmove(sender.blockobject.blockid)
        print('-movestatus-', movestatus)
        if movestatus == -1 then
            return g_showTipsById(3182)
        elseif movestatus == 0 then
            return g_showTipsById(3181)
        elseif movestatus == 1 then
            return g_showTipsById(3181)
        end
    end
end

function UIExpedition:roleMoveBetweenBlock()
    print('--rolemove nowstand--', self.nowstand)
    if #self.movepath > 0 then
        local node = table.remove(self.movepath, 1)
        local bfostand = self.nowstand
        self.nowstand = (node.row - 1) * self.mapSize.width + node.col
        print('即将移动到:')
        dump(node)
        if self:getCocosWolrdPos(bfostand).x >= self:getCocosWolrdPos(self.nowstand).x then
            self.role:setScaleX(-0.33)
            self.role.effect.Image_me:setScaleX(-3)
        else
            self.role:setScaleX(0.33)
            self.role.effect.Image_me:setScaleX(3)
        end
        local standp = self:getCocosWolrdPos(self.nowstand)
        standp.x = standp.x + self.nodes.Panel_land:getContentSize().width / 2
        standp.y = standp.y + 49
        self.role:setAnimation(0,"move",true)
        self.role:runAction(cc.Sequence:create(
                cc.MoveTo:create(0.5, standp),
                cc.CallFunc:create(handler(self, self.roleMoveBetweenBlock))
            )
        )
    else
        self:standAndOpenBlock()
    end
end

function UIExpedition:standAndOpenBlock()
    self.moving = nil
    self.role:setAnimation(0,"holdon",true)
    if self.standnode then
        local reader = expedition_pb.MSG_EXPEDITION_STAND_REQ()
        reader.blockid = (self.standnode.row - 1) * self.mapSize.width + self.standnode.col
        NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_STAND_REQ, reader)
    end
    if self.openobject then
        if self.openobject.btype == 1 or self.openobject.btype == 2 or self.openobject.btype == 3 or self.openobject.btype == 5 or self.openobject.btype == 6 then
            g_openDlgWithName('UIExpedUseBuild', nil, {block = self.openobject})
        elseif self.openobject.btype == 8 or self.openobject.btype == 11 then --印记 宝箱
            local reader = expedition_pb.MSG_EXPEDITION_CLICK_REQ()
            reader.blockid = self.openobject.blockid
            NetWorkManager.sendMsg(msg_pb.MSGID_EXPEDITION_CLICK_REQ, reader)
        elseif self.openobject.btype == 12 then --援军
            g_openDlgWithName('UIExpedSelectHero', nil, {blockid = self.openobject.blockid})
        elseif self.openobject.btype == 9 or self.openobject.btype == 13 or self.openobject.btype == 14 or self.openobject.btype == 15 or self.openobject.btype == 16 then --怪
            local blockdata = self:getBlockDatas(self.openobject.blockid)
            if blockdata.canpick == 1 then
                g_openDlgWithName('UIExpedMonsterReward', nil, {block = self.openobject, blockdata = blockdata})
            else
                g_openDlgWithName('UIExpedFight', nil, {block = self.openobject})
            end
        elseif self.openobject.btype == 4 then
            return g_showTipsById(3181)
        end
    end
end

function UIExpedition:getBlockRowsCols(blockid)
    local width = blockid % self.mapSize.width
    if width == 0 then
        width = self.mapSize.width
    end
    local height = math.ceil(blockid / self.mapSize.width)
    return width, height
end

function UIExpedition:getBlockObject(blockid)
    local width = blockid % self.mapSize.width
    if width == 0 then
        width = self.mapSize.width
    end
    local height = math.ceil(blockid / self.mapSize.width)
    return self.blocks[height][width]
end

function UIExpedition:getBlockDatas(blockid)
    for i,v in ipairs(ExpeditionCache.blocks) do
        if v.blockid == blockid then
            return v
        end
    end
end

-- 1   治疗剂
-- 2   医疗舱
-- 3   路障机关
-- 4   路障
-- 5   粮草
-- 6   法阵
-- 7   传送阵
-- 8   印记
-- 9   普通怪物
-- 10  障碍
-- 11  宝箱
-- 12  援军
-- 13  陷阱怪物
-- 14  陷阱伏兵
-- 15  复活怪物
-- 16  路障怪物
function UIExpedition:getBlockCanmove(blockid)
    local blockobj = self:getBlockObject(blockid)
    local blockdat = self:getBlockDatas(blockid)
    local status = -1
    if not blockdat then --地皮
        status = 1
    else
        if blockobj.btype == 0 then --出生点吧
            status = 1
        elseif blockobj.btype == 1 or blockobj.btype == 2 or blockobj.btype == 5 or blockobj.btype == 11 or blockobj.btype == 12 then
            if blockdat.opened == 1 then
                status = 1
            else
                --暂不能前往
                status = 0
            end
        elseif blockobj.btype == 4 then
            if blockdat.opened == 1 then
                status = 1
            else
                --此处无法通行
                status = -1
            end
        elseif blockobj.btype == 3 or blockobj.btype == 6 then
            status = 0
        elseif blockobj.btype == 7 or blockobj.btype == 8 then
            status = 1
        elseif blockobj.btype == 14 then --陷阱伏兵怪
            if blockdat.opened == 1 then
                local hpper
                if blockdat.item and #blockdat.item > 0 then
                    hpper = 0
                    for i,v in ipairs(blockdat.item) do
                        if v.hpper ~= 0 then
                            hpper = v.hpper
                        end
                    end
                end
                if hpper == 0 then
                    status = 1
                else
                    --暂不能前往
                    status = 0
                end
            else
                status = 1
            end
        elseif blockobj.btype == 9 or blockobj.btype == 13 or blockobj.btype == 15 or blockobj.btype == 16 then
            if blockdat.opened == 1 and blockdat.canpick == 0 then
                status = 1
            else
                --暂不能前往
                status = 0
            end
        elseif blockobj.btype == 10 then
            status = -1
        end
    end
    --此处无法通行
    return status
end

-- 进入关卡时触发
-- 击杀陷阱怪物后触发
-- 首次击杀指定怪物后触发
-- 开启路障机关后触发
-- 开启同一类型的全部法阵后触发
-- 触发首个印记后
function UIExpedition:openEventGuide(block)
    local groupid
    if block then
        if self.openobject and self.openobject.blockid == block.blockid then
            local event = g_tab('TAB_ExpeditionEvent', self.openobject.type)
            if self.openobject.btype ~= 15 and self.opendatas.opened == 0 and block.opened == 1 then
                if event.EventStory > 0 then
                    if self.openobject.btype == 6 then --同一类型的全部法阵后触发
                        local allopen = true
                        for i=1,self.blocknum do
                            local e = g_tab('TAB_ExpeditionEvent', self:getBlockObject(i).type)
                            if e.Type == event.Type and e.SubType == event.SubType then
                                if self:getBlockDatas(i).opened ~= 1 then
                                    allopen = false
                                end
                            end
                        end
                        if allopen then
                            if GameUserDefault.getString('exped_mcirc_'..event.SubType..'_'..g_player.id) ~= 'true' then
                                groupid = event.EventStory
                                GameUserDefault.setString('exped_mcirc_'..event.SubType..'_'..g_player.id, 'true')
                            end
                        end
                    elseif self.openobject.btype == 8 then
                    else
                        groupid = event.EventStory
                    end
                end
            end
            if self.openobject.btype == 15 and block.opened == 0 then
                if not g_manager:findMore('UILine', GameConst.FIGHT_TYPE_14001) then
                    g_showTipsById(3203)
                else
                    self.opentipsid = true
                end
                local exped_monster_ = GameUserDefault.getString('exped_monster_'..g_player.id)
                if exped_monster_ == '' then
                    groupid = event.EventStory
                    GameUserDefault.setString('exped_monster_'..g_player.id, 'true')
                end
            end
        end
    else
        local level = GameUserDefault.getString('exped_level_'..g_player.id)
        if level == '' then
            groupid = g_tab('TAB_ExpeditionLevel', self.levelid, 'LevelStory')
            GameUserDefault.setString('exped_level_'..g_player.id, 'true')
        end
    end
    if self.clickblockobj and self.clickblockdats and self.clickblockobj.btype == 8 and self.clickblockdats.opened == 0 and block.opened == 1 then
        local totals = 0
        local eu_Param = g_tab('TAB_ExpeditionEvent', self:getBlockObject(self.clickblockdats.blockid).type, 'u_Param')
        for i,v in ipairs(ExpeditionCache.blocks) do
            local u_Param = g_tab('TAB_ExpeditionEvent', self:getBlockObject(v.blockid).type, 'u_Param')
            if v.opened == 1 and eu_Param[1] == u_Param[1] then
                totals = totals + u_Param[2]
            end
        end
        if eu_Param[1] == 10 then
            g_openTips(string.format(g_getStrById(3218), '%', totals/100, '%'))
        else
            g_openTips(string.format(g_getStrById(3219), '%', totals/100, '%'))
        end
        local event = g_tab('TAB_ExpeditionEvent', self.clickblockobj.type)
        if event.EventStory then
            if GameUserDefault.getString('exped_signet_'..eu_Param[1]..'_'..g_player.id) ~= 'true' then
                groupid = event.EventStory
                GameUserDefault.setString('exped_signet_'..eu_Param[1]..'_'..g_player.id, 'true')
            end
        end
    end
    if groupid then
        if not g_manager:findMore('UILine', GameConst.FIGHT_TYPE_14001) then
            g_openDlgWithName('UIExpedGuide', DlgManager._ui, {groupid = groupid})
        else
            self.storygroupid = groupid
        end
    end
    self:countBufflist()
end

function UIExpedition:countBufflist()
    local attlist = {}
    for j=10,11 do
        local totals = 0
        for i,v in ipairs(ExpeditionCache.blocks) do
            local blockobject = self:getBlockObject(v.blockid)
            local u_Param = g_tab('TAB_ExpeditionEvent', blockobject.type, 'u_Param')
            if blockobject.btype == 8 and v.opened == 1 and j == u_Param[1] then
                totals = totals + u_Param[2]
            end
        end
        if totals > 0 then
            table.insert(attlist, {type = j, num = totals})
        end
    end
    if not self.cpoy_Text_attack then
        self.nodes.Text_life.initx = self.nodes.Text_life:getPositionX()
        self.cpoy_Text_attack = g_createRichLabelByCopy(self.nodes.Text_attack, '')
        self.cpoy_Text_life = g_createRichLabelByCopy(self.nodes.Text_life, '')
    end
    if #attlist == 0 then
        self.cpoy_Text_attack:hide()
        self.cpoy_Text_life:hide()
        self.nodes.Panel_add:hide()
    elseif #attlist == 1 then
        self.cpoy_Text_attack:hide()
        if attlist[1].type == 10 then
            self.cpoy_Text_life:setString(string.format(g_getStrById(3249), (attlist[1].num / 100).."%"))
        else
            self.cpoy_Text_life:setString(string.format(g_getStrById(3250), (attlist[1].num / 100).."%"))
        end
        self.cpoy_Text_life:setPositionX(self.nodes.Text_life.initx + self.nodes.Text_life:getContentSize().width / 2)
        self.cpoy_Text_life:show()
        self.nodes.Panel_add:show()
    elseif #attlist == 2 then
        self.cpoy_Text_life:setPositionX(self.nodes.Text_life.initx)
        if attlist[1].type == 10 then
            local str = string.format(g_getStrById(3249), (attlist[1].num / 100).."%".." "..g_tab("TAB_Attribute",3,"s_Describe").."+"..(attlist[2].num / 100).."%")
            self.cpoy_Text_life:setString(str)
            self.cpoy_Text_life:setPositionX(self.nodes.Text_life.initx + self.nodes.Text_life:getContentSize().width / 2)
            -- self.cpoy_Text_attack:setString(string.format(g_getStrById(3250), (attlist[2].num / 100).."%"))
        else
            local str = string.format(g_getStrById(3249), (attlist[2].num / 100).."%".." "..g_tab("TAB_Attribute",3,"s_Describe").."+"..(attlist[1].num / 100).."%")
            self.cpoy_Text_life:setString(string.format(g_getStrById(3249), (attlist[2].num / 100).."%"))
            self.cpoy_Text_life:setPositionX(self.nodes.Text_life.initx + self.nodes.Text_life:getContentSize().width / 2)

            -- self.cpoy_Text_attack:setString(string.format(g_getStrById(3250), (attlist[1].num / 100).."%"))
        end
        self.cpoy_Text_life:show()
        self.cpoy_Text_attack:show()
        self.nodes.Panel_add:show()
    end
end

function UIExpedition:update()
    if self.storygroupid and not g_manager:findMore('UILine', GameConst.FIGHT_TYPE_14001) then
        g_openDlgWithName('UIExpedGuide', DlgManager._ui, {groupid = self.storygroupid})
        self.storygroupid = nil
    end
    if self.opentipsid and not g_manager:findMore('UILine', GameConst.FIGHT_TYPE_14001) then
        g_showTipsById(3203)
        self.opentipsid = nil
    end
end

function UIExpedition:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_EXPEDITION_BLOCK_RESP and reader.returncode == 0 then
        for i,block in ipairs(reader.block) do
            self:openEventGuide(block)
            self:updateSingleBlock(block.blockid)
        end
    elseif msgid == msg_pb.MSGID_EXPEDITION_ENTER_RESP and reader.returncode == 0 then
        self:createBlockMap()
    elseif msgid == msg_pb.MSGID_EXPEDITION_CLICK_RESP and reader.returncode == 0 then
        g_award(reader)

        -- for i,level in ipairs(ExpeditionCache.level) do
        --     print(level.levelid , self._args.levelid)
        --     if level.levelid == self._args.levelid then
        --         if level.progress == 100 then
        --             g_openDlgWithName("UIChampionOver")
        --         end
        --         dump("刷新宝箱进度条",level.progress)
        --         self.nodes.Text_box_num:setString(math.floor(level.progress/100*self.boxnum + 0.5)..'/'..self.boxnum)
        --         self.nodes.LoadingBar_box:setPercent(level.progress)    
        --         break
        --     end
        -- end
    elseif msgid == msg_pb.MSGID_EXPEDITION_INIT_RESP and reader.returncode == 0 then
         for i,level in ipairs(ExpeditionCache.level) do
            print(level.levelid , self._args.levelid)
            if level.levelid == self._args.levelid then
                if level.progress == 100 then
                    g_openDlgWithName("UIChampionOver",nil,{levelid = self._args.levelid})
                    ExpeditionCache.levelid = nil
                end
                dump("刷新宝箱进度条",level.progress)
                self.nodes.Text_box_num:setString(math.floor(level.progress/100*self.boxnum + 0.5)..'/'..self.boxnum)
                self.nodes.LoadingBar_box:setPercent(level.progress)    
                break
            end
        end
    elseif msgid == msg_pb.MSGID_EXPEDITION_RESET_LEVEL_RESP and reader.returncode == 0 then
        local selectPage = self._args.selectPage
        self:close()
        if g_is_ios_check then
            -- g_openDlgWithName("UIStory", DlgManager._ui)
            g_openDlgWithName('UIExpedList',DlgManager._ui,{selectPage = selectPage})
        else
            g_openDlgWithName("UIHook",DlgManager._view)
            g_openDlgWithName("UIHookFunction",DlgManager._ui )
            g_openDlgWithName('UIExpedList',DlgManager._ui,{selectPage = selectPage})
        end

    elseif msgid == msg_pb.MSGID_EXPEDITION_UPDATE_STAND_RESP and reader.returncode == 0 then
        print('传送到:', ExpeditionCache.stand)
        local standp = self:getCocosWolrdPos(ExpeditionCache.stand)
        standp.x = standp.x + self.nodes.Panel_land:getContentSize().width / 2
        standp.y = standp.y + 49
        self.role:setPosition(standp)
        self:lockBlockScreen(ExpeditionCache.stand)
    end
end

return UIExpedition