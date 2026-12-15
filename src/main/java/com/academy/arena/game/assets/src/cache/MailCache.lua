local MailCache = {}

MailCache.allInfo = {}
function MailCache.initMailInfo(reader)
	MailCache.allInfo = {}
	for i,v in ipairs(reader.mail) do
		local mail = {}
		mail.id 		  	=v.id 		
		mail.title		    =v.title		
		mail.context		=v.context	
		mail.readed		    =v.readed		
		mail.create_time    =v.create_time
		mail.from 			=v.from
		mail.configid		=v.configid
		mail.attachment 	= {}
		if v.readed then
			mail.readedIndex = 1
		else
			mail.readedIndex = 0
		end

		for k,m in ipairs(v.attachment) do
			local data = {}
			data.itemid = m.itemid
			data.count = m.count
			table.insert(mail.attachment,data)
		end
		table.insert(MailCache.allInfo,mail)
	end

	MailCache.sortTable()
end

function MailCache.sortTable()
	table.sort( MailCache.allInfo, function (a,b)
		return g_sort_table_max(a,b,{"create_time","readedIndex","id"})
	end )

	-- dump(MailCache.allInfo,"邮件信息")
end

function MailCache.addMailInfo(reader)
	for i,v in ipairs(reader.mail) do
		local mail = {}
		mail.id 		  	=v.id 		
		mail.title		    =v.title		
		mail.context		=v.context	
		mail.readed		    =v.readed		
		mail.create_time    =v.create_time
		mail.from 			=v.from
		mail.configid		=v.configid
		mail.attachment 	= {}
		if v.readed then
			mail.readedIndex = 1
		else
			mail.readedIndex = 0
		end
		for k,m in ipairs(v.attachment) do
			local data = {}
			data.itemid = m.itemid
			data.count = m.count
			table.insert(mail.attachment,data)
		end
		table.insert(MailCache.allInfo,mail)
	end

	-- local mail = {}
	-- mail.id 		  	=reader.mail.id 		
	-- mail.title		    =reader.mail.title		
	-- mail.context		=reader.mail.context	
	-- mail.readed		    =reader.mail.readed		
	-- mail.create_time    =reader.mail.create_time
	-- mail.from 			=reader.mail.from
	-- mail.attachment 	= {}

	-- for k,m in ipairs(reader.mail.attachment) do
	-- 	local data = {}
	-- 	data.itemid = m.itemid
	-- 	data.count = m.itemid
	-- 	table.insert(mail.attachment,data)
	-- end
	table.insert(MailCache.allInfo,mail)
	MailCache.sortTable()
end

function MailCache.getInfo(id)
	for i,v in ipairs(MailCache.allInfo) do
		if v.id == id then
			return v
		end
	end
end

function MailCache.removeInfoByIds(ids)
	for i,id in ipairs(ids) do
		MailCache.removeInfoById(id)
	end
end

function MailCache.removeInfoById(id)
	table.removebyvalue(MailCache.allInfo,MailCache.getInfo(id))
end

function MailCache.checkPush()
	if not g_checkFuncOpen(15,false) then
		return
	end
	for i,v in ipairs(MailCache.allInfo) do
		if not v.readed then
			return true
		end
	end
end

function MailCache.updateReadState()
	for i,v in ipairs(MailCache.allInfo) do
		if #v.attachment ~=0 then
			v.readed = true
		end
		if v.readed then
			v.readedIndex = 1
		else
			v.readedIndex = 0
		end
	end
	MailCache.sortTable()
end

function MailCache.updateReadByState(id)
	for i,v in ipairs(MailCache.allInfo) do
		if v.id == id then
			v.readed = true
			if v.readed then
				v.readedIndex = 1
			else
				v.readedIndex = 0
			end
		end
	end
	MailCache.sortTable()
end

function MailCache.onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MAIL_LOAD_RESP then
		if reader.returncode == 0 then
			MailCache.initMailInfo(reader)
			DlgManager:showReddot()
		end
	elseif msgId == msg_pb.MSGID_MAIL_NEW_RESP then
		if reader.returncode == 0 then
			MailCache.addMailInfo(reader)
			DlgManager:showReddot()
		end
	elseif msgId == msg_pb.MSGID_MAIL_ALL_READ_RESP then
		if reader.returncode == 0 then
			MailCache.updateReadState()
			DlgManager:showReddot()
			if reader.award and #reader.award > 0 then
				HistoryCache.checkAward(reader.award)
			end
		end
	elseif msgId == msg_pb.MSGID_MAIL_READ_RESP then
		if reader.returncode == 0 then
			MailCache.updateReadByState(reader.id)
			DlgManager:showReddot()
			-- if reader.award and #reader.award > 0 then
			-- 	HistoryCache.checkAward(reader.award)
			-- end
		end
	elseif msgId == msg_pb.MSGID_MAIL_DELETE_RESP then
		if reader.returncode == 0 then
			local ids = {}
			for i,v in ipairs(reader.mailid) do
				ids[i] = v
			end
			
			MailCache.removeInfoByIds(ids)
		end
	end
end

function MailCache.reddotNewMail()
	local num = 0
	for i,v in ipairs(MailCache.allInfo) do
		if not v.readed then
			num = num + 1
		end
	end
	if num == 0 then
		return false
	end
	return true, num
end

function MailCache.reddotMailReward(pushtype, mailid)
	for i,v in ipairs(MailCache.allInfo) do
		if v.id == mailid then
			return not v.readed and #v.attachment > 0
		end
	end
end

return MailCache