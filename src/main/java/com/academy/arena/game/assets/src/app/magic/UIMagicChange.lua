local UIMagicChange = class("UIMagicChange",UIBase)

function UIMagicChange:onInit( ... )
    display.loadSpriteFrames("res/plist/UIMagic.plist","res/plist/UIMagic.png")
    self.csbPath = "res/ccs/UIMagicChange.csb"
	self:createNode()
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.closeUI))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_100.png",self)
    self._type = self._args._type
    self.line_type = self._args.line_type
    self.line_index = self._args.line_index
    self.line = self._args.lineups
    self.uiline = self._args.uiline
    self.isOpenUnseal = g_player.lv >= g_tab("TAB_GlobleValue",10467,"Value")
    self.ListView_magic = g_seekWidgetByName(self._root,"ListView_magic")
    dump(self.line)
    self.Panel_magic = g_seekWidgetByName(self._root,"Panel_magic")
    ArtifactCache.unlockNewEquip = nil
    PushManager.push()
    self:setList()
end

function UIMagicChange:setList( ... )
    self.ListView_magic:removeAllChildren()
    local magicData = ArtifactCache.getArtifact()
    dump(self._type)
    if self._type == GameConst.FIGHT_TYPE_10002 then
        magicData = {}
        local NationalArena = g_tab('TAB_NationalArena', CompetitionCache.getMyRank())
        dump(NationalArena)
        for i,v in ipairs(NationalArena.u_TeamArtifact) do
            local data = {}
            data.configid  = v --配置id
            data.exp       = 0      --经验
            data.lv        = NationalArena.ArtifactLv       --等级
            data.skilllv   = NationalArena.ArtifactSkill  --技能等级
            data.refinelv  = NationalArena.ArtifactRefine --静炼等级
            data.sealcount = 0 --封印数量
            data.skinid    = 0   --幻化id
            data.attribute = {} --升级增加属性
            table.insert(magicData, data)
        end
    end
    table.sort( magicData, function ( a,b )
        return a.configid < b.configid
    end )
    for i,v in ipairs(magicData) do
        local item = self.Panel_magic:clone()
        local Text_magic_name = g_seekWidgetByName(item,"Text_magic_name")
        local Panel_magic_item = g_seekWidgetByName(item,"Panel_magic_item")
        local Image_lock = g_seekWidgetByName(item,"Image_lock"):hide()
        local eff_panel = g_seekWidgetByName(item,"Panel_eff")
        local Text_magic_des = g_seekWidgetByName(item,"Text_magic_des")
        local Image_change = g_seekWidgetByName(item,"Image_change")
        local Image_line_num = g_seekWidgetByName(item,"Image_line_num"):hide()
        local Text_seal = g_seekWidgetByName(item,"Text_seal")
        local Image_seal = g_seekWidgetByName(item,"Image_seal"):hide()
        local Button_look = g_seekWidgetByName(item,"Button_look",handler(self,self.look))
        Button_look.data = v.configid
        local Text_no_open = g_seekWidgetByName(item,"Text_no_open"):hide()
        local Button_equip = g_seekWidgetByName(item,"Button_equip",handler(self,self.equip))
        Button_equip.data = v
        Button_equip:setName("Button_equip_"..i)
        local Button_unloads = g_seekWidgetByName(item,"Button_unloads",handler(self,self.unloads))
        Button_unloads.data = v
        local Text_magic_num = g_seekWidgetByName(item,"Text_magic_num"):hide()
        if self.isOpenUnseal then
            Image_seal:show()
            Text_magic_num:show()
            local reLv = ArtifactCache.artReponLv(v.configid)
            if reLv < 0 then
                Image_seal:hide()
            end
            Text_seal:setString(string.format(g_getStrById(14440),reLv))
            local str = ""
            if reLv and reLv > 0 then
                local info = ArtifactCache.reopen[1]
                for _i,_v in ipairs(ArtifactCache.reopen) do
                    if _v.id <= ArtifactCache.reopen_lv and v.configid == _v.MagicId then
                        info = _v
                    end
                end
                local skill = ArtifactCache.reopen[reLv]
                str = str .. string.format( g_getStrById(4728),(info.Show / 100)..'%')
            end
            if ArtifactCache.bless_lv > 1 then
                str = str .. string.format(g_getStrById(4722),(ArtifactCache.blessing[ArtifactCache.bless_lv].AttGet/100).."%")
            end
            Text_magic_num:setString(str)
        end
        if #self.line > 0 and self.line[self.line_index].weaponid ~= 0 and self.line[self.line_index].weaponid == v.configid then
            Button_equip:hide()
            Button_unloads:show()
        else
            Button_equip:show()
            Button_unloads:hide()
        end
        if self._type == GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_5004 or self._args.uiline.line_type == 32 or  self._type == GameConst.FIGHT_TYPE_2004 then
            for i,line in ipairs(self.line) do
                if self.line_index ~= line.index + 1 and line.weaponid == v.configid then
                    Button_equip:hide()
                    Button_unloads:hide()
                    g_loadTextureByCode(Image_line_num, 'res/icon/UIFight/line_team_'..(line.index + 1)..'.png',self)
                    Image_line_num:show()
                end
            end
        end
        local data = g_tab("TAB_Artifact",v.configid)
        local str1

        local str2 = ""
        if v.lv >1 then
            str2 = "+"..v.lv
        end
        local str3 = ""
        -- if self.magicData.refinelv > 0 then
            if string.find(FAXINGNAME,"obt") or FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
                str3 = "["..g_getStrById(562).."+"..v.refinelv.."]"
            else
                str3 = "【"..g_getStrById(562).."+"..v.refinelv.."】"
            end
        -- end
        -- local nitem = G_ItemAll:icon({configid = v.Icon,netData = {}})
        -- Panel_magic_item:addChild(nitem)
        -- dump(data)
        -- Panel_magic_item:hide()

        -- g_loadTextureByCode(Panel_magic_item,"res/icon/Magic/magic_"..data.Icon..".png")
        local mgceffect  = GameEffect.createEffect(self,4,18,nil,nil,false,false)
        mgceffect:addTo(eff_panel)
        mgceffect:setPosition(eff_panel:getContentSize().width/2,eff_panel:getContentSize().height/2 )
        mgceffect:setAnimation(0,"animation_2",true)

        local skillData
        if self._type == 0 then
            skillData = LocalData.skillModel[g_tab("TAB_Artifact",v.configid,"Skill")][ArtifactCache.getArtifact()[v.configid].skilllv]
        else
            skillData = LocalData.skillModel[g_tab("TAB_Artifact",v.configid,"Skill")][v.skilllv]
        end
        if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
            local tc, tw = g_createRichLabelByCopy(Text_magic_des, '#C(#BA6824)'..skillData.s_Describe)
            local width = math.min(Text_magic_des:getContentSize().width,tw + 20)
            tc:setContentSize(width,0)
            tc:ignoreContentAdaptWithSize(false)
            tc:formatText()
        elseif FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            local tc, tw = g_createRichLabelByCopy(Text_magic_des, '#C(#BA6824)'..skillData.s_Describe)
            local width = math.min(Text_magic_des:getContentSize().width,tw + 20)
            tc:setContentSize(width,0)
            tc:ignoreContentAdaptWithSize(false)
            tc:formatText()
        else
            Text_magic_des:setString(g_stringSplitName(skillData.s_Describe,80))
        end
        
        str1 = data.s_Name
        if v.skinid == 0 then
            Image_change:hide()
            g_loadTextureByCode(Panel_magic_item,"res/icon/Magic/magic_"..data.Icon..".png",self)
            -- str1 = data.s_Name
        else
            Image_change:show()
            local skinData = g_tab("TAB_ArtifactTrans",v.skinid)
            g_loadTextureByCode(Panel_magic_item,"res/icon/Magic/magic_"..skinData.Icon..".png",self)
            
        end
        
        Text_magic_name:setString(str1)
        -- self:addReddot(self.__cname, Button_equip, -6, -5, ArtifactCache.reddotArtifactEquip, 1, v.configid)
        -- if i == #ArtifactCache.artifact then
        --     self:showReddot()
        -- end
        self.ListView_magic:pushBackCustomItem(item)
    end
end

function UIMagicChange:closeUI()
    self:close()
end

function UIMagicChange:releaseChildren()
   
end

function UIMagicChange:getSkillMagicId(_type)
    local skillAtt = {}
    for i,v in ipairs(g_tabSrc("TAB_ArtifactSkillUp")) do
        if v.GroupID == g_tab("TAB_Artifact",self._type,"Skill") then
            table.insert( skillAtt,v )
        end
    end

    return skillAtt
end

function UIMagicChange:look( sender )
    g_openDlgWithName("UITipsMagic",nil,{magicType = sender.data})
end

function UIMagicChange:equip( sender )
    if g_manager:find("UIWeakGuide") then
        g_closeDlgWithName("UIWeakGuide")
    end
    -- if self._type == 0 then
    --     self.uiline:setTempLineupWeapon(sender.data.configid)
    -- else

    if self._type == GameConst.FIGHT_TYPE_10002 then
        for i,v in ipairs(self.line) do
            if v.weaponid == sender.data.configid then
                return g_showTipsById(2857)
            end
        end
        self.uiline:setTempLineupWeapon(sender.data.configid)
    elseif self._type == GameConst.FIGHT_TYPE_5004 or self._args.uiline.line_type == 32 or self._type == GameConst.FIGHT_TYPE_2004 then
        for i,v in ipairs(self.line) do
            if v.weaponid == sender.data.configid then
                return g_showTipsById(2857)
            end
        end
        self.uiline:setTempLineupWeapon(sender.data.configid)
    elseif g_manager:findMore("UILine") then
        for i,v in ipairs(self.line) do
            if v.weaponid == sender.data.configid then
                return g_showTipsById(2857)
            end
        end
        self.uiline:setTempLineupWeapon(sender.data.configid)   
    else
        local lineups = table.clone(g_player.lineups[self.line_type][self.line_index])
        if self:ishasHero(lineups) then
            lineups = self.line[self.line_index]
        end
        local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
        readerline.lineuptype = self.line_type
        readerline.index = 0
        readerline.formationid = lineups.formationid
        readerline.heartenid = lineups.heartenid
        readerline.relieferid = lineups.relieferid
        readerline.weaponid = sender.data.configid
        for i,v in ipairs(lineups.heroid) do
            readerline.heroid:append(v)
        end
        for i,v in ipairs(lineups.cards) do
            readerline.cards:append(v)
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)
        self.uiline:setTempLineupWeapon(sender.data.configid)
    end
    self:close()
end

function UIMagicChange:ishasHero(lineups)
    local notHero = true
    for i,v in ipairs(lineups.heroid) do
        if v ~= 0 then
            notHero = false
        end 
    end
    return notHero
end

function UIMagicChange:unloads( sender )
    -- if self._type == 0 then
    --     self.uiline:setTempLineupWeapon(0)
    --     self.line[self.line_index].weaponid = 0
    --     self:setList()
    -- else
    if self._type == GameConst.FIGHT_TYPE_10002 or self._type == GameConst.FIGHT_TYPE_5004 or self._args.uiline.line_type == 32 or self._type == GameConst.FIGHT_TYPE_5004 then
        self.uiline:setTempLineupWeapon(0)
         self.line[self.line_index].weaponid = 0
        self:setList()
    else
        local lineups = table.clone(g_player.lineups[self.line_type][self.line_index])
        if self:ishasHero(lineups) then
            lineups = self.line[self.line_index]
        end
        local readerline = lineup_pb.MSG_LINEUP_SAVE_REQ()
        readerline.lineuptype = self.line_type
        readerline.index = 0
        readerline.formationid = lineups.formationid
        readerline.heartenid = lineups.heartenid
        readerline.relieferid = lineups.relieferid
        readerline.weaponid = 0
        lineups.weaponid = 0
        for i,v in ipairs(lineups.heroid) do
            readerline.heroid:append(v)
        end
        for i,v in ipairs(lineups.cards) do
            readerline.cards:append(v)
        end
        self.uiline:setTempLineupWeapon(0)
        self:setList()
        NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,readerline)
    end
end
return UIMagicChange