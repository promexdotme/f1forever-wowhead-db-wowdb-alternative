local _, A = ...
function A.LinkedTip(id,tip)
    local links=(A.Data.QuestTipLinks or {})[id] or {}
    local body=tip
    for i=#links,1,-1 do
        local pos,label,area,x,y=unpack(links[i])
        local last=pos+#label-1
        if tip:sub(pos,last)==label and A.Data.Maps[area] and x>0 and x<100 and y>0 and y<100 then
            body=body:sub(1,pos-1)..("|cff80dfff|Hf1tip:%d|h%s|h|r"):format(i,label)..body:sub(last+1)
        end
    end
    return body,links
end

-- Chat limits are in bytes. A sentence without spaces can span several messages.
function A.SendTipText(prefix, tip, channel, target, send)
    local line=prefix
    local capacity=255-#prefix
    for word in tip:gmatch("%S+") do
        if line~=prefix and #line+1+#word>255 then
            send(line,channel,nil,target)
            line=prefix
        end
        while #word>capacity do
            local last=capacity
            while word:byte(last+1)>=128 and word:byte(last+1)<192 do last=last-1 end
            send(prefix..word:sub(1,last),channel,nil,target)
            word=word:sub(last+1)
        end
        line=line..(line==prefix and "" or " ")..word
    end
    if line~=prefix then send(line,channel,nil,target) end
end
