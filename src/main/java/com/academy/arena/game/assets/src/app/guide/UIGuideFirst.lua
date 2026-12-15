local UIGuideFirst = class("UIGuideFirst",UIBase)

function UIGuideFirst:onInit()
	self.csbPath = "res/ccs/UIGuideFirst.csb"
    self:createNode()
    self.closing = true
    
    self.Panel_main = g_seekWidgetByName(self._root,"Panel_main")
    self.Text_guide_des = g_seekWidgetByName(self.Panel_main,"Text_guide_des")
    self.Text_guide_name = g_seekWidgetByName(self.Panel_main,"Text_guide_name")
    self.initSize = self.Text_guide_des:getFontSize()

    self.Text_guide_des:setString(g_getStrById(1767))
    self.Text_guide_name:setString(g_player.name)
    
    self.ListView_history = g_seekWidgetByName(self._root,"ListView_history")
    self.Panel_main_history = g_seekWidgetByName(self._root,"Panel_main_history")
    self.Text_next = g_seekWidgetByName(self._root,"Text_next")
    self.Image_1 = g_seekWidgetByName(self._root,"Image_1")

    self.story = {}
    self.StoryType = self._args.StoryType
    if self.StoryType == 1 then
        for i,v in ipairs(g_tabSrc("TAB_MainStory")) do
            if v.StoryGroup == self._args.StoryGroup and v.StoryLevel == self._args.StoryLevel then
                table.insert(self.story,v)
            end
        end
    elseif self.StoryType == 2 then
        for i,v in ipairs(g_tabSrc("TAB_FirstFightDialogue")) do
            if v.StoryGroup == self._args.StoryGroup then
                table.insert(self.story,v)
            end
        end
        self:setDrawInitpos()
     elseif self.StoryType == 3 then
        for i,v in ipairs(g_tabSrc("TAB_DueldiskStory")) do
            if v.StoryGroup == self._args.StoryGroup then
                table.insert(self.story,v)
            end
        end
        self:setDrawInitpos()
    elseif self.StoryType == 4 then
        for i,v in ipairs(g_tabSrc("TAB_StoneOceanStory")) do
            if v.StoryGroup == self._args.StoryGroup then
                table.insert(self.story,v)
            end
        end
        self:setDrawInitpos()
    end
    self:drawUI()
end

function UIGuideFirst:setBackBlack()
    self.nodes.Panel_touch:setBackGroundColorOpacity(255)
end

function UIGuideFirst:setDrawInitpos()
    self.nodes.Image_right:setPositionY(232)
    self.nodes.Image_left:setPositionY(232)
end

function UIGuideFirst:drawUI()    
    if #self.story > 0 then
        local v = self.story[1]
        if v.DrawingDir == 1 then
            self.nodes.Image_left:show()
            self.nodes.Image_right:hide()
            if v.RoleDrawing == 1 then
                v.RoleDrawing = g_player.gender --1男 2女
            end
            if GAME_NAME == "xiyou" then
                g_loadTextureByCode(self.nodes.Image_left, 'res/icon/HeroDraw/herodraw_'..v.RoleDrawing..'.png',self)
            else
                g_loadTextureByCode(self.nodes.Image_left, 'res/icon/HeroMvp/heromvp_'..v.RoleDrawing..'.png',self)
            end
        else
            self.nodes.Image_left:hide()
            self.nodes.Image_right:show()
            if v.RoleDrawing == 1 then
                v.RoleDrawing = g_player.gender --1男 2女
            end
            if GAME_NAME == "xiyou" then
                g_loadTextureByCode(self.nodes.Image_right, 'res/icon/HeroDraw/herodraw_'..v.RoleDrawing..'.png',self)
            else
                g_loadTextureByCode(self.nodes.Image_right, 'res/icon/HeroMvp/heromvp_'..v.RoleDrawing..'.png',self)
            end
        end
        self.Text_guide_name:setString(v.s_RoleName)
        if v.Isbig and v.Isbig == 1 then
            self.Text_guide_des:setFontSize(36)
        else
            self.Text_guide_des:setFontSize(self.initSize)
        end
        self.Text_guide_des:setString(v.s_Des)
        self.idx = 1
        if self.StoryType == 2 then
            if v.s_Sound ~= '0' then
                AudioUtils.stopEffect()
                AudioUtils.playEffect(v.s_Sound, nil, true)
            end
        elseif self.StoryType == 1 then
            if v.s_Voice ~= '0' then
                AudioUtils.stopEffect()
                AudioUtils.playEffect(v.s_Voice, nil, true)
            end
        end
        g_seekWidgetByName(self._root,"Panel_touch_2",handler(self,self.nextTallk))
    end
    if self.StoryType == 2 then
        local reader = player_pb.MSG_PLAYER_FIRST_BATTLELOG_REQ()
        reader.processid = self.story[self.idx].id
        NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_FIRST_BATTLELOG_REQ, reader)
    end
end

function UIGuideFirst:nextTallk( sender )
    if self.StoryType == 2 then
        local reader = player_pb.MSG_PLAYER_FIRST_BATTLELOG_REQ()
        reader.processid = self.story[self.idx].id
        NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_FIRST_BATTLELOG_REQ, reader)
    end
    if self.idx == #self.story then
        AudioUtils.stopEffect()
        if self.StoryType == 1 then
            if g_manager:findMore('UILine', GameConst.FIGHT_TYPE_1001) then
                g_manager:findMore('UILine', GameConst.FIGHT_TYPE_1001):setOperaImplantStage(self._args.StoryGroup)
            end
        elseif self.StoryType == 3 then
            if g_manager:findMore('UILine', GameConst.FIGHT_TYPE_2001) then
                g_manager:findMore('UILine', GameConst.FIGHT_TYPE_2001):setOperaImplantStage(self._args.StoryGroup)
            end
        elseif self.StoryType == 2 then
            if g_manager:find('UITheFirst') then
                g_manager:find('UITheFirst'):nextBegin()
            else
                g_openDlgWithName("UIRole", DlgManager._border)
            end
        end
        g_closeDlgWithName("UIGuideFirst")
    else
        self.idx = self.idx + 1
        local v = self.story[self.idx]
        if v then
            if v.DrawingDir == 1 then
                self.nodes.Image_left:show()
                self.nodes.Image_right:hide()
                if v.RoleDrawing == 1 then
                    v.RoleDrawing = g_player.gender --1男 2女
                end
                if GAME_NAME == "xiyou" then
                    g_loadTextureByCode(self.nodes.Image_left, 'res/icon/HeroDraw/herodraw_'..v.RoleDrawing..'.png',self)
                else
                    g_loadTextureByCode(self.nodes.Image_left, 'res/icon/HeroMvp/heromvp_'..v.RoleDrawing..'.png',self)
                end
            else
                self.nodes.Image_left:hide()
                self.nodes.Image_right:show()
                if v.RoleDrawing == 1 then
                    v.RoleDrawing = g_player.gender --1男 2女
                end
                if GAME_NAME == "xiyou" then
                    g_loadTextureByCode(self.nodes.Image_right, 'res/icon/HeroDraw/herodraw_'..v.RoleDrawing..'.png',self)
                else
                    g_loadTextureByCode(self.nodes.Image_right, 'res/icon/HeroMvp/heromvp_'..v.RoleDrawing..'.png',self)
                end
            end
            self.Text_guide_name:setString(v.s_RoleName)
            if v.Isbig and v.Isbig == 1 then
                self.Text_guide_des:setFontSize(36)
            else
                self.Text_guide_des:setFontSize(self.initSize)
            end
            self.Text_guide_des:setString(v.s_Des)
            if self.StoryType == 2 then
                if v.s_Sound ~= '0' then
                    AudioUtils.stopEffect()
                    AudioUtils.playEffect(v.s_Sound, nil, true)
                end
            elseif self.StoryType == 1 then
                if v.s_Voice ~= '0' then
                    AudioUtils.stopEffect()
                    AudioUtils.playEffect(v.s_Voice, nil, true)
                end
            end
        end
    end
end

return UIGuideFirst