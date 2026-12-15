--[[
富文本类
local str = "#C(#ff11ff L00ff00 Uwww.baidu.com)你好#C(#ff0000)hello world#I(T0)res/common/cell.png"


#N(E)4   N代表node E代表特效 4 代表uieffect id

local args = {fontName = fontName,str = str,fontSize = 20}
local richText = RichText:create(args)
richText:setSize(cc.size(200, -1))
richText:addTouchListener(function(url)
    print(url)
end)
richText:setPosition(cc.p(300,300))
richText:setAlignmentType() 设置对齐方式
richText:formatText()刷新大小，这个函数要慎用，除非在不知道高度的情况下使用；第一次调用会比较耗时后面
调用就正常。

注意：
锚点是左上角开始的，貌似设置不好使
图片显示支持plist
一定要以颜色开头
在第二次设置字符串的时候要重新设置先坐标，和大小
]]

NIL_FLAG = 0x00        	    --无
ITALICS_FLAG = 0x01        	--斜体
BOLD_FLAG = 0x02          	--粗体
UNDERLINE_FLAG = 0x04      	--下划线
STRIKETHROUGH_FLAG = 0x08  	--删除斜线
URL_FLAG = 0x010           	--超链接
OUTLINE_FLAG = 0x020        --描边
SHADOW_FLAG = 0x040        	--阴影
GLOW_FLAG = 0x080    	  	--高亮

RICH_ALIGNMENTTYPE = {
	LEFT = 0,  
	CENTRE = 1, 
	RIGHT = 2, 
}

local TEXT_TYPE = 0x010         	--文本类型              
local UNDERLINE_TYOE = 0x02         --下划线             
local IMAGE_TYPE = 0x03             --图片
local OUTO_TYPE = 0x04              -- 自动类型  
 
local find = string.find
local sub = string.sub

local RichText = class("RichText", function()
	return ccui.RichText:create()
end)

function RichText:create(args)
	local label = RichText.new()
	if label then
		label:init(args)
	end
	return label
end

--[[
flag 这里效果只包括描边,加粗,高亮,阴影这个是所有文本的统一属性，如果下划线文字颜色，需要
根据具体文本设置；除此之外，效果值可以叠加，如需要阴影和高亮（SHADOW_FLAG + GLOW_FLAG）
]]
function RichText:init(args)
	assert(args,"RichText:create(args) is error")
	self._itemLsit = {} 											   				-- 所有文本
	self._touchListener = nil 										   				--回调函数
	self._ibnSize		= nil --固定大小，在用其他控件替换的时候，把其他控件大小保存后面设置

	self:setData(args)

	-- self:setOpenUrlHandler(handler(self, self.openUrlHandler))
	self:insertElement()
end

function RichText:setData(args)
	self._content 		= args.str and args.str or ""								--文本
	self._flag 			= args.flag and args.flag or NIL_FLAG						--效果
	self._fontName  	= args.fontName and args.fontName or ""						--文件名
	self._fontSize  	= args.fontSize and args.fontSize or 16						--字体大小
	self._outlineColor  = args.outlineColor and args.outlineColor or cc.BLACK       --描边颜色 需要传flag否则不起效
	self._shadowColor 	= args.shadowColor and args.shadowColor or cc.BLACK         --阴影颜色 需要传flag
	self._glowColor 	= args.glowColor and args.glowColor or cc.WHITE           	--高亮颜色 需要传flag
	self._lineHeight 	= args.lineHeight or 0
	self._lineSpace 	= args.lineSpace or 0
end

function RichText:openUrlHandler(url)
	if self._touchListener then
		self._touchListener(url)
	end
end

function RichText:setAlignmentType(align)
	self:setHorizontalAlignment(align)
end

function RichText:addTouchListener(func)
	self._touchListener = func
end

--保存固定大小
function RichText:setIbnSize(size)
	self._ibnSize = size
end

function RichText:setSize(size)
	if not size then 
		return 
	end

	self:ignoreContentAdaptWithSize(false)
	self:setContentSize(size)
end

--[[
设置字符串
]]
function RichText:setString(text) 
	text = tostring(text)
	if self._content == text then
		return 
	end
	
	self:clear()
	if self._ibnSize then
		self:setSize(self._ibnSize)
	end
	
	self._content = text
	self:insertElement()
end


function RichText:getString()
	return self._content
end

function RichText:clearEffect()
	self._flag = NIL_FLAG 
end


function RichText:setEffect(flag)
	self._flag = flag 
end

--[[
加入元素
]]
function RichText:insertElement()
	if self._content[1] ~= '#' then
		self._content = "#C(#FFFFFF)" .. self._content
	end

	local list = self:parseString(self._content)
	local item 

	for i,v in ipairs(list) do

		local tab = self:parseInfo(v.info)
		if tab and tab.nType == "label" then
			item = self:createText(v.content,i,tab)
			self:pushBackElement(item)
			table.insert(self._itemLsit,item)
		end
		
		if tab and tab.nType == "image" then
			item = self:createImage(v.content,i,tab)
			self:pushBackElement(item)
			table.insert(self._itemLsit,item)
		end 

		if tab and tab.nType == "node" then
			item = self:createNode(v.content,i,tab)
			self:pushBackElement(item)
			table.insert(self._itemLsit,item)
		end 

		if not tab then
			item = self:createText(v.content,i)
			self:pushBackElement(item)
			table.insert(self._itemLsit,item)
		end
	end
end

function RichText:clear()
	for i,v in ipairs(self._itemLsit) do
		self:removeElement(v)
	end
	self._itemLsit = {}
end

function RichText:createNode(str,index,info)
	local effect = self._flag
	local color = cc.WHITE
	local opacity = 255
	local customNode = nil
	if info.btnResType then
		customNode = ccui.Button:create(g_getdecode(str),g_getdecode(str),g_getdecode(str),info.btnResType)
	end

	if info.eff then
		customNode = GameEffect.createEffect(self,4,str,nil,nil,false).effect
		customNode:setAnimation(0,"animation",true)
	end

	local node = ccui.RichElementCustomNode:create(effect, color, opacity, customNode)

	return node
end

--[[
创建文本
]]
function RichText:createText(str,index,info)
	local lineColor = cc.WHITE
	local fontColor = cc.WHITE
	local url = ""
	local effect = self._flag
	if info and info.line_color then
		lineColor = g_3bTo4f(info.line_color)
		effect = effect + UNDERLINE_FLAG
	end

	if info and info.url then
		url = info.url
		effect = effect + URL_FLAG
	end

	if info and info.xieti then
		url = info.url
		effect = effect + ITALICS_FLAG
	end
	if info and info.color then
		fontColor = info.color
	end
	local text = ccui.RichElementText:create(	
										index,     			--下标
										fontColor,  		--文本颜色
										255,       			--透明度
										str,				--文本
										self._fontName,		--文本文件名
										self._fontSize,		--字体大小
										effect,				--效果
										url,				--超链接
										self._outlineColor,	--描边颜色
										2,					--描边宽度
										self._shadowColor,	--阴影颜色
										cc.size(1,-1),		--阴影大小
										1,			  		--阴影半径
										self._glowColor,	 --高亮颜色
										-- lineColor 	      	--下划线颜色
										self._lineHeight,
										self._lineSpace
										)
	return text
end


--[[
创建图片
@filePath 如果是数字就表示需要映射本地表显示
]]
function RichText:createImage(filePath,index,tab)
	local resType = tab and tab.resType or 0
	print("resType==" .. resType)
	return ccui.RichElementImage:create(index, cc.WHITE, 255, filePath,tab.url,resType) 
end

--[[
解析字符串
]]
function RichText:parseString(str)
	local info,text
    local start,endPos = find(str,"#%a%b()")
    local list = {}

    if not start or not endPos then --常规文本
    	table.insert(list, {content = str})
    	return list
	end

    while true do
        start,endPos = find(str,"#%a%b()")

        if not start or not endPos then
            break
        end

        info = sub(str,start,endPos)
        str = sub(str,endPos+1, #str)

        start,_ = find(str,"#%a")
        if not start then
            text = sub(str,0, #str)
        else
        	text = sub(str,0, start-1)
        end

        table.insert(list, {content = text,info = info})
    end
    return list
end

--[[
解析颜色 
]]
function RichText:parseInfo(colorStr)
	if not colorStr or #colorStr == 0 then
		return
	end

	local function subStr(str)
		str = sub(str,4,#str-1)

		local tab = string.split(str, " ")
		local t = {}

		--后续可以技术扩展
		for i,v in ipairs(tab) do
			if sub(v,1,1) == "#" then
				t["color"] = g_convertColor(sub(v,2,#v))
			elseif sub(v,1,1) == "L" then
				t["line_color"] = g_convertColor(sub(v,2,#v))
			elseif sub(v,1,1) == "U" then 
				t["url"] = sub(v,2,#v)
			elseif sub(v,1,1) == "T" then  --图片资源类型
				t["resType"] = sub(v,2,#v)
			elseif sub(v,1,1) == "P" then  --斜体
				t["xieti"] = sub(v,2,#v)
			elseif sub(v,1,1) == "B" then  --按钮
				t["btnResType"] = sub(v,2,#v)
			elseif sub(v,1,1) == "E" then  --特效
				t["eff"] = sub(v,2,#v)
			end
		end
		return t
	end

	local t = subStr(colorStr)
	if sub(colorStr,2,2) == 'C' then       -- 文本
		t["nType"] = "label"
		return t
	elseif sub(colorStr,2,2) == 'I' then   --显示图片
		t["nType"] = "image"
		return t
	elseif sub(colorStr,2,2) == 'N' then   --预留自动类型
		t["nType"] = "node"
		return t
	end
end

return RichText