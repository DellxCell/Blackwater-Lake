-- Blackwater Lake 1.1 as a Kronos mod (mods/blackwater_lake), without editing
-- any Kronos file (Kronos workshop rules: https://github.com/Divity/kronos-data/wiki).
-- Up to 0.2.133 Blackwater patched four Kronos files (launcher, HUD, and both
-- Cursed Survival Mayhem allowlists), which the launcher reported as Outdated.
-- Everything here goes through what Kronos and the game already make public:
--   * menu rows: the same method Veytharion's Gauntlet (rex_arena) uses. After
--     each launcher publish, the launcher's Ashwood rows are copied as
--     "Blackwater Lake": Survival 1000000008/09 -> 1000000200/201 and Cursed
--     Survival 1000000068/69 -> 1000000202/203. Starting one runs the
--     launcher's own Ashwood start; on that start's public request the record
--     is replaced by a copy whose POI setting (0xdddf7dca1a52e591) is
--     zone_lakefront, as the old launcher patch did. The launcher's records are
--     never changed.
--   * Cursed Survival with the Mayhem relic: Kronos' CSM_MAYHEM_P1.prepare (a
--     public table) is wrapped for Blackwater requests only. With the relic it
--     arms Mayhem as Kronos' own Ashwood Cursed row (POI ashwood) and sets the
--     Blackwater route dvar 0x4bd1a7c0e93f2b56 to "mayhem". The POI dvar stays
--     zone_lakefront (0.3.2: so the loading screen is the lake's); in the match
--     zm_blackwater_lake_mayhem.gsc sets ashwood only while it runs Kronos'
--     csm_survival check, then sets the lake again before Survival main.
--     1.1: without the relic it is armed the same way with Mayhem off (route
--     "cursed"), because Kronos saves a Cursed Survival match only when armed.
--   * Save & Quit (1.1): a lake save has its own file next to Ashes of the
--     Damned's. zm_blackwater_lake_save.gsc writes it; the save list, Resume and
--     the lobby are handled here ("blackwater save" below).
--   * HUD: Kronos' HUD hides the quest tracker (hideQuest). During a Blackwater
--     match only, while the quest widget is built, the KINDS handler for the
--     quest widget is skipped, so the native Restore Power tracker stays.
-- Lines go to poi_reg.log as "lua: blackwater: ..." (KRONOS.log).
do
local G=_G
local old=rawget(G,"BLACKWATER_LAKE_MOD")
if type(old)=="table" and old.installed then return end
local C=rawget(G,"CLUA")
local hash=type(C)=="table" and C.PushXHash or rawget(G,"xhash")
if type(hash)~="function" then return end

local A={version="1.1",installed=false,logged={},publishing=false,card_sources={},card_titles={}}
rawset(G,"BLACKWATER_LAKE_MOD",A)

local function log(message)
    local K=rawget(G,"KRONOS")
    if type(K)=="table" and type(K.log)=="function" and pcall(K.log,"blackwater: "..message) then return end
    local debug_print=rawget(G,"DebugPrint")
    if type(debug_print)=="function" then pcall(debug_print,"k1 blackwater: "..message) end
end
local function once(key,message)
    if A.logged[key]~=message then A.logged[key]=message;log(message) end
end
A.log=log

-- id: our row; source: the launcher row we copy and whose start runs.
local ROWS={{id=1000000200,source=1000000008,cursed=false},{id=1000000201,source=1000000009,cursed=false},
    {id=1000000202,source=1000000068,cursed=true},{id=1000000203,source=1000000069,cursed=true}}
local SOURCE,ROW_OF={},{}
for _,spec in ipairs(ROWS) do SOURCE[spec.id]=spec.source;ROW_OF[spec.source]=spec.id end
A.ROWS=ROWS
local OWNER="blackwater_lake_mod"
local TITLE="Blackwater Lake"
local DESC="Survive at the lake, cabin, and surrounding cliffs."
local IMAGE="blackwater_lake_save"
local CARD_PREFIX="blackwater_lake_mod_card_"
local MAP="zm_sat_firefly"
local POI_KEY,POI,ASHWOOD="0xdddf7dca1a52e591","zone_lakefront","ashwood"
local ROUTE_KEY="0x4bd1a7c0e93f2b56"
local CURSED_ASSET="zm_rb_r_mod_survival"
-- Kronos' save slot setting, and the mode of the save it has for zm_sat_firefly.
local SLOT_KEY,ASHES_SAVE_KEY="0xa29c4a22748b998f","0x8edb5112575b1bf7"
local CONTEXT_KEY="0xda1eb79d992f0e28"
local SAVE_LIST_KEY,SAVE_SLOT="kronos_bo6_var","blackwater_lake"
-- The words zm_blackwater_lake_save.gsc writes; the power itself is the match's.
local SAVE_WORDS={survival="zm_rb_survival",survival_power="zm_rb_survival",
    cursed="zm_rb_r_mod_survival",cursed_power="zm_rb_r_mod_survival"}
-- Where the Ashes Survival save was made, in the same list, and Kronos' own
-- Survival locations on this map.
local ASHES_PLACE,ASHES_MODE="blackwater_ashes","zm_rb_survival"
local ASHES_PLACES={ashwood=true,zone_farm=true,zone_exit115=true,zone_launchpad=true}
local SAVE_MODES={zm_rb_survival="Survival",zm_rb_r_mod_survival="Cursed Survival"}
local SAVE_ROWS={zm_rb_survival=1000000200,zm_rb_r_mod_survival=1000000202}
local SAVE_TILE="blackwater_lake_save_tile"
local READY_KEY="blackwater_lake_save_ready"
local BASE="frontEnd.playlists.category"
-- The launcher's playlist row fields (its data.fields).
local FIELDS={"name","desc","mapName","subCategoryName","image","index","minPlayerSize","maxPlayerSize",
    "minPartySize","maxPartySize","timeLimit","scoreLimit","numRounds","isNew","isFeatured","gamemodekey",
    "xpScale","weaponXpScale","battlePassXpScale","isLimitedTime","ID","playMenuRef","tags","missionName",
    "startTime","endTime","isTimerHidden","isOneParty","isRestrictF2P","isCasualQuickplay",
    "isZMSurvivalPlaylist","ZMCursedTierMin","ZMCursedTierMax","isOpen","isPersistentLobby","isExternal",
    "attestationPolicy"}

local unpack=rawget(G,"unpack") or table.unpack
local function slot(t,s)
    if type(t)~="table" then return end
    local v=rawget(t,s);if v~=nil then return v,s end
    local k=hash(s);v=rawget(t,k);if v~=nil then return v,k end
end
local function member(t,s)
    local v=slot(t,s);if v~=nil then return v end
    if type(t)~="table" and type(t)~="userdata" then return end
    local ok;ok,v=pcall(function() return t[s] end)
    if ok and v~=nil then return v end
    ok,v=pcall(function() return t[hash(s)] end);if ok then return v end
end
local function path(t,...)
    for i=1,select("#",...) do t=member(t,select(i,...));if t==nil then return end end
    return t
end
local function pack(...) return {n=select("#",...),...} end
local function copy(t)
    local out={};for k,v in pairs(t) do out[k]=v end;return out
end
local function put(t,name,value)
    local _,key=slot(t,name)
    rawset(t,key or hash(name),value)
end
local function pair(c,p) return tostring(c)..":"..tostring(p) end
local function hook(owner,name,make)
    local original,key=slot(owner,name)
    if type(original)~="function" then error("missing original hook: "..name) end
    local replacement=make(original)
    rawset(owner,key,replacement)
    if rawget(owner,key)~=replacement then error("original table rejected hook: "..name) end
end
local function mine(entry) return type(entry)=="table" and entry.category_ref==OWNER end

local function dvar_text(name)
    local get=slot(rawget(G,"Dvar"),"0x254084d7ca2317bb")
    local push=type(C)=="table" and C.PushXHashDvar
    if type(get)~="function" or type(push)~="function" then return nil end
    local ok,value=pcall(function() return get(push(name)) end)
    if ok and type(value)=="string" then return value end
end
A.dvar_text=dvar_text
-- The launcher's and Kronos' own way to write a dvar: ExecNow "set #x3<16 hex>".
local function set_dvar(key,value)
    local engine=rawget(G,"Engine")
    local exec=slot(engine,"0xeb81a5136c5503e4") or slot(engine,"ExecNow")
    if type(exec)~="function" then return false,"ExecNow unavailable" end
    local ok,why=pcall(exec,"set #x3"..string.sub(key,3).." \""..value.."\"",0)
    local now=dvar_text(key)
    return now==value,(ok and "" or tostring(why).." ").."now "..tostring(now)
end
A.set_dvar=set_dvar
local function in_frontend()
    local f=slot(rawget(G,"Engine"),"InFrontend")
    if type(f)~="function" then return nil end
    local ok,value=pcall(f)
    if ok and type(value)=="boolean" then return value end
end
local function launcher_request()
    local launcher=rawget(G,"LUMEN_ZM_LOCAL_START")
    local request=type(launcher)=="table" and rawget(launcher,"request") or nil
    if type(request)=="table" then return request end
end
-- A Blackwater match: our start request (the launcher keeps it until it
-- returns from gameplay), otherwise the gameplay script's own rule.
local function lake_match()
    if in_frontend()~=false then return false,"frontend" end
    local request=launcher_request()
    if request and request.blackwater_lake==true then return true,"request" end
    local map=dvar_text("ui_mapname")==MAP or dvar_text("mapname")==MAP
    if map and dvar_text(POI_KEY)==POI then return true,"poi" end
    if map and dvar_text(ROUTE_KEY)=="used" then return true,"route" end
    return false,"other"
end
A.lake_match=lake_match

-- A copy of the launcher's Ashwood record with the lake POI, as the old
-- launcher patch made it. The launcher's own record is not changed.
local function lake_record(record)
    if type(record)~="table" or record.map~=MAP or type(record.configuration)~="table" then
        error("unexpected Ashwood record")
    end
    local result=copy(record);local configuration={};local found=0
    for i,entry in ipairs(record.configuration) do
        if type(entry)=="table" and entry.key==POI_KEY then
            local changed=copy(entry);changed.value=POI;configuration[i]=changed;found=found+1
        else configuration[i]=entry end
    end
    if found~=1 then error("expected one POI setting in the Ashwood record, found "..found) end
    result.configuration=configuration;result.poi=POI;result.blackwater_lake=true
    return result
end
A.lake_record=lake_record

-- [blackwater names begin]
-- In-match and loading-screen map name (Rex Arena's proven hooks): MapInfo
-- 0x615ea1db2da9249a (loading screen title) and 0x5c034961620dbc3c (the game's
-- map-name lookup) answer "Blackwater Lake" for zm_sat_firefly during a
-- Blackwater match.
local function hook_loading_name()
    if A.loading_hooked then return true end
    local mapinfo=rawget(G,"MapInfo")
    local original,key=slot(mapinfo,"0x615ea1db2da9249a")
    if type(original)~="function" then return false end
    local replacement=function(...)
        local result=pack(original(...))
        local yes,why=lake_match()
        if yes and type(result[1])=="string" and result[1]~="" then
            once("loadname","loading screen map name "..TITLE.." ("..why..", was "..result[1]..")")
            result[1]=TITLE
        end
        return unpack(result,1,result.n)
    end
    rawset(mapinfo,key,replacement)
    A.loading_hooked=rawget(mapinfo,key)==replacement
    once("loadhook",A.loading_hooked and "loading screen name hook on" or "loading screen name hook rejected")
    return A.loading_hooked
end
local function hook_map_lookup()
    if A.map_lookup_hooked then return true end
    local mapinfo=rawget(G,"MapInfo")
    local original,key=slot(mapinfo,"0x5c034961620dbc3c")
    if type(original)~="function" then return false end
    local replacement=function(map,...)
        local result=pack(original(map,...))
        if map==MAP and type(result[1])=="string" and result[1]~="" then
            local yes,why=lake_match()
            if yes then
                once("lookup","map name lookup "..TITLE.." ("..why..", was "..result[1]..")")
                result[1]=TITLE
            end
        end
        return unpack(result,1,result.n)
    end
    rawset(mapinfo,key,replacement)
    A.map_lookup_hooked=rawget(mapinfo,key)==replacement
    once("lookuphook",A.map_lookup_hooked and "map name lookup hook on" or "map name lookup hook rejected")
    return A.map_lookup_hooked
end
A.hook_loading_name=hook_loading_name
A.hook_map_lookup=hook_map_lookup
pcall(hook_loading_name)
pcall(hook_map_lookup)
-- [blackwater names end]

-- [blackwater hud begin]
-- Kronos' HUD (Assets/Lua/ui/LUIFPSCounter.lua, unchanged) wraps
-- MenuBuilder.BuildRegisteredType; for the quest widget (5985ec6e703283a7) it
-- looks up its handler with the global ipairs over its KINDS table and calls
-- hideQuest, which moves the native tracker off screen. During a Blackwater
-- match this outer wrapper swaps ipairs only for the duration of that one
-- build: in a table holding the quest and scoreboard-tabs entries, the quest
-- handler is replaced by a no-op and put back right after. Other widgets,
-- maps and the scoreboard Objective tab keep Kronos' behavior.
local QUEST,TABS="5985ec6e703283a7","b77b78aaf5b5d1d1"
local function bypass() end
local function quest_kind(t)
    return t~=nil and string.find(string.lower(tostring(t)),QUEST,1,true)~=nil
end
local function keep_tracker(original)
    return function(t,...)
        if not quest_kind(t) then
            if (A.hud_seen or 0)<3 and in_frontend()==false then
                A.hud_seen=(A.hud_seen or 0)+1
                log("in-match widget type form #"..A.hud_seen..": "..tostring(t))
            end
            return original(t,...)
        end
        local lake,why=lake_match()
        if not lake then return original(t,...) end
        local previous=rawget(G,"ipairs")
        if type(previous)~="function" then return original(t,...) end
        local changed={}
        local wrapper=function(value,...)
            if type(value)=="table" then
                local quest,tabs
                for i=1,32 do
                    local entry=rawget(value,i)
                    if entry==nil then break end
                    if type(entry)=="table" then
                        if rawget(entry,1)==QUEST and type(rawget(entry,2))=="function" then quest=entry end
                        if rawget(entry,1)==TABS then tabs=true end
                    end
                end
                if quest and tabs and rawget(quest,2)~=bypass then
                    changed[#changed+1]={entry=quest,previous=rawget(quest,2)}
                    rawset(quest,2,bypass)
                end
            end
            return previous(value,...)
        end
        rawset(G,"ipairs",wrapper)
        local result=pack(pcall(original,t,...))
        if rawget(G,"ipairs")==wrapper then rawset(G,"ipairs",previous) end
        for i=#changed,1,-1 do
            local item=changed[i]
            if rawget(item.entry,2)==bypass then rawset(item.entry,2,item.previous) end
        end
        A.hud_builds=(A.hud_builds or 0)+1
        once("hudkeep","quest tracker kept on the HUD ("..why..", Kronos hide step skipped: "..tostring(#changed>0)..")")
        if not result[1] then error(result[2],0) end
        return unpack(result,2,result.n)
    end
end
A.keep_tracker=keep_tracker
local function hook_hud()
    local builder=rawget(G,"MenuBuilder")
    local current=type(builder)=="table" and rawget(builder,"BuildRegisteredType")
    if type(current)~="function" then return false end
    if current==A.hud_wrapper then return true end
    local wrapped=keep_tracker(current)
    rawset(builder,"BuildRegisteredType",wrapped)
    if rawget(builder,"BuildRegisteredType")~=wrapped then once("hudhook","HUD hook rejected");return false end
    A.hud_wrapper=wrapped
    A.hud_layers=(A.hud_layers or 0)+1
    once("hudhook","HUD quest hook on (layer "..A.hud_layers..")")
    return true
end
A.hook_hud=hook_hud
pcall(hook_hud)
-- [blackwater hud end]

-- [blackwater mayhem begin]
-- Kronos' Cursed Survival Mayhem module (Assets/Lua/csm_mayhem_relic_post.lua,
-- unchanged) accepts only its own 16 rows. Its prepare is wrapped here for
-- Blackwater requests only (request.record.blackwater_lake); every other
-- request goes to Kronos untouched.
local function relic_chosen(controller)
    local getter=slot(rawget(G,"ZMRELIC"),"0xd2720f9b536bb057")
    if type(getter)~="function" then return false,"relic getter unavailable" end
    local ok,chosen=pcall(getter,controller)
    return ok and chosen==true,tostring(ok)..":"..tostring(chosen)
end
local function lake_prepare(original,csm,request,...)
    if request.resume or request.asset~=CURSED_ASSET then
        return original(request,...)
    end
    local row=ROW_OF[request.id] or request.id
    local chosen,reading=relic_chosen(request.controller)
    local name="Cursed start "..tostring(row)..(chosen and " with the Mayhem relic" or " without the Mayhem relic ("..reading..")")
    local proxy=copy(request)
    proxy.record={map=request.record.map,poi=ASHWOOD,maxparty=request.record.maxparty}
    local ok,accepted,message=pcall(original,proxy,...)
    if not ok or accepted~=true then
        if type(csm.reset)=="function" then pcall(csm.reset) end
        log(name..": Kronos refused the Ashwood handoff: "..tostring(ok and message or accepted))
        -- Without the relic only Save & Quit needs the handoff; the match can start.
        if not chosen then return true end
        return false,type(message)=="string" and message or "Blackwater Lake Mayhem handoff failed."
    end
    -- 0.3.2: the POI dvar stays zone_lakefront (lake loading screen); the
    -- gameplay helper sets ashwood only around Kronos' own in-match check.
    local route_ok,route_note=set_dvar(ROUTE_KEY,chosen and "mayhem" or "cursed")
    if not route_ok then
        if type(csm.reset)=="function" then pcall(csm.reset) end
        set_dvar(ROUTE_KEY,"none")
        log(name..": route dvar not set ("..route_note..")")
        if not chosen then return true end
        return false,"Blackwater Lake Mayhem could not be armed."
    end
    request.bwl_mayhem=chosen or nil
    log(name..": armed as Kronos' Ashwood row "..tostring(request.id)..", POI stays the lake")
    return true
end
local function wrap_csm()
    local csm=rawget(G,"CSM_MAYHEM_P1")
    if type(csm)~="table" or type(rawget(csm,"prepare"))~="function" then return false end
    if rawget(csm,"prepare")==A.csm_prepare then return true end
    local original=rawget(csm,"prepare")
    local wrapped=function(request,...)
        if type(request)~="table" or type(request.record)~="table" or request.record.blackwater_lake~=true then
            return original(request,...)
        end
        return lake_prepare(original,csm,request,...)
    end
    rawset(csm,"prepare",wrapped)
    A.csm_prepare=wrapped
    once("csmhook","Mayhem prepare wrapped for Blackwater (module version "..tostring(rawget(csm,"version"))..")")
    return true
end
function A.refuse_save(message)
    log(message)
    local K1=rawget(G,"KRONOS_RETAIL_K1")
    if type(K1)=="table" and type(K1.saveError)=="function" then K1.saveError(message) end
    return false
end
-- Before the first round is over there is nothing to save. The match script says
-- when there is, and only once it has taken over the game's save.
function A.save_refused()
    local ready=dvar_text(READY_KEY)
    if ready=="1" then return false end
    A.refuse_save(ready=="0" and "Blackwater Lake saves at the end of each round. Finish this round first."
        or "The Blackwater Lake save could not be prepared. The match has not been ended.")
    return true
end
-- Kronos' Cursed Survival save checks in the match that the location setting is
-- still the one it was armed with, Ashwood, and that the save slot is Ashes'
-- (a resumed lake match has the lake's). Both read so only from just before the
-- request until the save; zm_blackwater_lake_save.gsc sets the lake again when
-- the game saves, or soon after if Kronos refuses.
local function wrap_csm_save()
    local csm=rawget(G,"CSM_MAYHEM_P1")
    local original=type(csm)=="table" and rawget(csm,"requestCheckpointSave")
    if type(original)~="function" then return false end
    if original==A.csm_save then return true end
    local wrapped=function(...)
        if not lake_match() then return original(...) end
        if A.save_refused() then return false end
        if dvar_text(POI_KEY)~=POI then return original(...) end
        local own=A.own_slot~=nil and A.own_slot()
        local moved,note=set_dvar(POI_KEY,ASHWOOD)
        if own then A.write_slot(MAP) end
        local result=pack(pcall(original,...))
        local accepted=result[1] and result[2]==true
        if not accepted then
            set_dvar(POI_KEY,POI)
            if own then A.write_slot(SAVE_SLOT) end
        end
        log("Cursed Survival save at the lake: requested "..tostring(accepted)..", location handed over "..tostring(moved).." "..note)
        if not result[1] then error(result[2],0) end
        return unpack(result,2,result.n)
    end
    rawset(csm,"requestCheckpointSave",wrapped)
    A.csm_save=wrapped
    once("csmsave","Cursed Survival save request wrapped for Blackwater")
    return true
end
A.wrap_csm_save=wrap_csm_save
pcall(wrap_csm_save)
A.wrap_csm=wrap_csm
pcall(wrap_csm)
-- Every start clears a route left from an earlier start.
local function clear_route(why)
    local value=dvar_text(ROUTE_KEY)
    if value~=nil and value~="" and value~="none" then
        local ok,note=set_dvar(ROUTE_KEY,"none")
        once("routeclear","route dvar "..value.." cleared before "..why..": "..tostring(ok).." "..note)
    end
end
A.clear_route=clear_route
-- [blackwater mayhem end]

-- [blackwater save begin]
-- Kronos keeps one saved game per map, in the file its save slot setting names.
-- A lake save has its own: kronos/saves/blackwater_lake.json, next to Ashes of
-- the Damned's zm_sat_firefly.json (zm_blackwater_lake_save.gsc). Kronos' menus
-- only know the slots of its own maps, so the dvar getter answers Ashes' slot for
-- ours, and Kronos' save checks and saved-game start work as they are. The lake
-- save is listed from "blackwater_lake=<word>" in kronos_bo6_var, which Kronos
-- keeps through a restart. Ashes' own save is never read or written here.
-- One thing is added for it: Kronos does not know where a Survival save was made.
-- It starts the location at "null" with every launch of the game, and a Survival
-- match without one has no spawn and falls back to the menus. The location is
-- remembered when an Ashes Survival match is saved, and set again on Resume.
local save_getters=setmetatable({},{__mode="k"})
local raw_get,raw_set,slot_dvar
-- The mode of the lake save while Kronos starts it: Kronos checks that Ashes'
-- slot holds the mode it starts, whether there is an Ashes save or not. Its own
-- list (listing) is still made from what is really there.
local resuming,listing=nil,false
local function expected_mode()
    if listing then return nil end
    if resuming then return resuming end
    local K1=rawget(G,"KRONOS_RETAIL_K1")
    local request=type(K1)=="table" and rawget(K1,"nativeResume")
    if type(request)=="table" and request.bwl_lake==true then return request.gt end
end
local function hook_save_slot()
    if raw_get then return true end
    local dvars=rawget(G,"Dvar")
    local get,key=slot(dvars,"0x254084d7ca2317bb")
    if type(get)~="function" then get,key=slot(dvars,"GetDvarString") end
    local set=slot(dvars,"0x1e3cb005036e0c0f") or slot(dvars,"SetDvarString")
    local push=type(C)=="table" and C.PushXHashDvar
    if type(get)~="function" or type(set)~="function" or type(push)~="function" then return false end
    local slot_key,ashes_key=push(SLOT_KEY),push(ASHES_SAVE_KEY)
    if slot_key==nil or ashes_key==nil then return false end
    local function normalize(name,original)
        if save_getters[original] then return end
        local function normalized(dvar,...)
            if dvar==ashes_key then
                local mode=expected_mode()
                if mode then return mode end
            end
            local value=original(dvar,...)
            if dvar==slot_key and value==SAVE_SLOT then return MAP end
            return value
        end
        save_getters[normalized]=original
        rawset(dvars,name,normalized)
    end
    normalize(key,get)
    local alias=rawget(dvars,"GetDvarString")
    if key~="GetDvarString" and type(alias)=="function" then normalize("GetDvarString",alias) end
    raw_get,raw_set,slot_dvar=get,set,slot_key
    return true
end
-- Whether the slot really is the lake's, and the way to change it.
function A.own_slot()
    if not raw_get then return false end
    local ok,value=pcall(raw_get,slot_dvar)
    return ok and value==SAVE_SLOT
end
function A.write_slot(value)
    if not raw_set then return false end
    pcall(raw_set,slot_dvar,value)
    local ok,now=pcall(raw_get,slot_dvar)
    return ok and now==value
end
-- The mode of the lake save, and its word in Kronos' list; nil without a save.
local function saved_lake()
    for name,word in string.gmatch(dvar_text(SAVE_LIST_KEY) or "","([^;=]+)=([^;]*)") do
        if name==SAVE_SLOT then
            local mode=SAVE_WORDS[word]
            return mode,mode and word or nil
        end
    end
end
A.saved_lake=saved_lake
local function ashes_place()
    for name,place in string.gmatch(dvar_text(SAVE_LIST_KEY) or "","([^;=]+)=([^;]*)") do
        if name==ASHES_PLACE then return ASHES_PLACES[place] and place or nil end
    end
end
A.ashes_place=ashes_place
-- Our entry last: Kronos cuts a full list from the front. The others stay.
local function keep_listed(own,word)
    local text,out=dvar_text(SAVE_LIST_KEY) or "",{}
    for entry in string.gmatch(text,"[^;]+") do
        if string.match(entry,"^([^=]*)=")~=own then out[#out+1]=entry end
    end
    out[#out+1]=own.."="..word
    local moved=table.concat(out,";")..";"
    local push=type(C)=="table" and C.PushXHashDvar
    if moved~=text and raw_set and type(push)=="function" then pcall(raw_set,push(SAVE_LIST_KEY),moved) end
end
local function save_picture(stem)
    local push=type(C)=="table" and C.PushXHashAsset
    if type(push)~="function" then return nil end
    local ok,value=pcall(push,stem)
    if ok then return value end
end
-- The row and its two pictures, as the user confirmed them in 0.2.45-0.2.48.
-- Kronos checks a row's mode against Ashes' slot before it selects or starts
-- it; this row always says what that check reads.
local function lake_save_row(mode)
    local launcher=rawget(G,"LUMEN_ZM_LOCAL_START")
    local resolve=type(launcher)=="table" and launcher.resolveSavedGame
    if type(resolve)~="function" then return nil end
    local ok,record=pcall(resolve,MAP,mode)
    if not ok or type(record)~="table" then return nil end
    record=copy(record);record.label=SAVE_MODES[mode]
    local pictures={icon=save_picture(SAVE_TILE),background=save_picture(IMAGE)}
    return setmetatable({map=MAP,record=record,label=TITLE.." - "..record.label,bwl_lake=mode},{
        __index=function(_,key)
            if key=="gt" then return tostring(dvar_text(ASHES_SAVE_KEY)) end
            return pictures[key]
        end,
        -- Kronos writes both pictures from the Ashes card after it has the rows.
        __newindex=function(row,key,value)
            if pictures[key]==nil then rawset(row,key,value) end
        end})
end
-- Kronos' resume does not apply the launcher's match settings. Two of them make
-- a lake start what it is: the Rampage Inducer is on, and the Ashes quest flags,
-- which Kronos' resume command turns on, are off.
local function set_command(key,value) return "set #x3"..string.sub(key,3).." "..value..";" end
local RAMPAGE_KEY="0x54d97c81fc15dc50"
local LAKE_SETTINGS=set_command(POI_KEY,POI)..set_command(RAMPAGE_KEY,"1")
-- A dvar's hash in the console spelling the launcher uses for every setting.
local function console_name(name)
    local push=type(C)=="table" and C.PushXHashDvar
    local ok,value=pcall(push,name)
    local text=ok and string.lower(tostring(value)) or ""
    local hex=string.match(text,"#x%d(%x+)") or string.match(text,"0x(%x+)")
    if hex and #hex<=16 then return "#x3"..string.rep("0",16-#hex)..hex end
end
local function lake_command(prefix)
    -- Kronos writes the quest flags by plain name; a script may not see those.
    prefix=string.gsub(prefix,"set ([%w_]+) 1;",function(name)
        if string.sub(name,1,7)~="enable_" and name~="skip_zm_rh_validation" then return nil end
        return "set "..(console_name(name) or name).." 0;"
    end)
    -- Both again after the launch, as Kronos' own Survival starts do for the
    -- location: the launch may reset the game's own settings.
    return prefix..LAKE_SETTINGS..set_command(ROUTE_KEY,"resume").."xpartygo;"..LAKE_SETTINGS
end
-- The place of the save, before and after the launch as in lake_command, with the
-- Rampage Inducer on as in every Survival start of the launcher. Without a place:
-- what an earlier lake match in this session left set goes back to Kronos' defaults.
local function ashes_command(prefix,place)
    local set,after,route="","",dvar_text(ROUTE_KEY)
    if place then
        set=set_command(POI_KEY,place)..set_command(RAMPAGE_KEY,"1")
        after=";"..set
    elseif dvar_text(POI_KEY)==POI then
        set=set_command(POI_KEY,"null")..set_command(RAMPAGE_KEY,"0")
    end
    if route~=nil and route~="" and route~="none" then set=set..set_command(ROUTE_KEY,"none") end
    if set=="" then return nil end
    return prefix..set.."xpartygo"..after
end
local function install_saves()
    local K1=rawget(G,"KRONOS_RETAIL_K1")
    if type(K1)~="table" or A.save_owner==K1 or type(rawget(K1,"savedEntries"))~="function"
        or type(rawget(K1,"resumeEntry"))~="function" or type(rawget(K1,"dispatchSave"))~="function" then return false end
    if not hook_save_slot() then once("saves","saved games not hooked: dvar functions unavailable");return false end
    hook(K1,"savedEntries",function(original)
        return function(...)
            listing=true
            local result=pack(pcall(original,...))
            listing=false
            if not result[1] then error(result[2],0) end
            local rows=result[2]
            local mode,word=saved_lake()
            local listed=type(rows)=="table" and K1.enabled and in_frontend()==true
            local place=listed and ashes_place()
            if place then keep_listed(ASHES_PLACE,place) end
            local row=mode and listed and lake_save_row(mode)
            if row then
                local at=1
                for index,entry in ipairs(rows) do
                    if type(entry)=="table" and entry.map==MAP then at=index+1 end
                end
                table.insert(rows,at,row)
                keep_listed(SAVE_SLOT,word)
                once("saverow","saved game listed as "..row.label.." ("..word..")")
            end
            return unpack(result,2,result.n)
        end
    end)
    -- When Kronos fills the list again it looks for the row that was selected by
    -- map and mode, which the lake shares with Ashes.
    if type(rawget(K1,"selectRetailSave"))=="function" then
        local selected={}
        hook(K1,"selectRetailSave",function(original)
            return function(controller,index,...)
                local screen=rawget(K1,"retailSaveHooks")
                local rows=type(screen)=="table" and type(screen.rows)=="table" and screen.rows[controller]
                local row=type(rows)=="table" and rows[index]
                if row and row.map==MAP and screen.preparing and selected[controller]~=nil then
                    for other,entry in ipairs(rows) do
                        if entry.map==MAP and (entry.bwl_lake~=nil)==selected[controller] then index=other;row=entry end
                    end
                end
                local result=pack(original(controller,index,...))
                if result[1]==true and row then
                    if row.map==MAP then selected[controller]=row.bwl_lake~=nil else selected[controller]=nil end
                end
                return unpack(result,1,result.n)
            end
        end)
    end
    hook(K1,"resumeEntry",function(original)
        return function(entry,...)
            if type(entry)~="table" or entry.map~=MAP then return original(entry,...) end
            local lake=entry.bwl_lake
            -- Kronos adds its configured test bots inside this call.
            local bots=rawget(G,"__kronosBotsAdded")
            if lake then
                if saved_lake()~=lake then
                    log("the lake save changed after it was listed")
                    if type(K1.saveError)=="function" then
                        K1.saveError("This saved-game entry changed. Open Continue Saved Game again.")
                    end
                    return false
                end
                entry={map=MAP,gt=lake,record=entry.record,label=entry.label}
                resuming=lake
                rawset(G,"__kronosBotsAdded",true)
            end
            local result=pack(pcall(original,entry,...))
            if lake then resuming=nil;rawset(G,"__kronosBotsAdded",bots) end
            if not result[1] then error(result[2],0) end
            local request=rawget(K1,"nativeResume")
            if result[2]~=true or type(request)~="table" or request.map~=MAP or request.gt~=entry.gt then
                return unpack(result,2,result.n)
            end
            local prefix=type(request.command)=="string" and string.match(request.command,"^(.-)xpartygo$")
            if lake then
                request.bwl_lake=true
                -- The match reads the save file its slot names, so ours goes in now.
                if not prefix or not A.write_slot(SAVE_SLOT) then
                    log("saved lake match not started: own slot "..tostring(A.own_slot())..", command "..tostring(request.command))
                    if type(K1.cancelNativeResume)=="function" then
                        K1.cancelNativeResume(request,"The Blackwater Lake saved launch command is unavailable.",true)
                    end
                    return false
                end
                request.command=lake_command(prefix)
                log("resuming the saved lake match in "..lake..", slot "..SAVE_SLOT)
                -- Kronos cuts log lines at about 180 characters.
                for i=1,#request.command,120 do log("launch command: "..string.sub(request.command,i,i+119)) end
            elseif prefix then
                local place=entry.gt==ASHES_MODE and ashes_place() or nil
                local command=ashes_command(prefix,place)
                if command then request.command=command end
                log("resuming a stock Ashes save in "..tostring(entry.gt)..", location "
                    ..(place or entry.gt==ASHES_MODE and "not known" or "not needed"))
            end
            return unpack(result,2,result.n)
        end
    end)
    -- The game's own save writes an empty file before the first round is over, and
    -- Kronos ends the match with it. The slot itself is the match script's part.
    hook(K1,"dispatchSave",function(original)
        return function(...)
            if K1.savePending or K1.saveDispatch then return original(...) end
            if lake_match() then
                if A.save_refused() then return false end
            elseif A.own_slot() and dvar_text("ui_mapname")==MAP and in_frontend()==false then
                -- Every other start sets its own slot; this match would replace the lake save.
                return A.refuse_save("The Ashes of the Damned save could not be prepared. The match has not been ended.")
            end
            local place=not lake_match() and in_frontend()==false and dvar_text("ui_mapname")==MAP
                and dvar_text(CONTEXT_KEY)==ASHES_MODE and dvar_text(POI_KEY)
            local result=pack(original(...))
            if result[1]==true and place and ASHES_PLACES[place] then
                keep_listed(ASHES_PLACE,place)
                log("Ashes Survival save made at "..place)
            end
            return unpack(result,1,result.n)
        end
    end)
    A.save_owner=K1
    once("saves","saved games hooked")
    return true
end
A.install_saves=install_saves
pcall(install_saves)
-- [blackwater save end]

local function install()
    if A.installed then return true end
    if rawget(G,"BLACKWATER_LAKE_MOD")~=A then return false end
    local state=rawget(G,"LUMEN_ZM_LOCAL_START")
    local catalogue=type(state)=="table" and rawget(state,"catalogue")
    if type(catalogue)~="table" or type(catalogue.by_id)~="table" or type(catalogue.by_pair)~="table"
        or type(catalogue.publish)~="function" then
        return false
    end
    local engine,lobby,playlist=rawget(G,"Engine"),rawget(G,"Lobby"),rawget(G,"Playlist")
    local play_menu=rawget(G,"PLAY_MENU")
    local constructor=member(member(rawget(G,"LUI"),"DataSourceInGlobalModel"),"new")
    local frontend=slot(engine,"InFrontend")
    local party_id=member(member(lobby,"PartyUIData"),"PLAYLIST_ID")
    local required={{lobby,"0x10ee58fa8f81e28a"},{playlist,"DoPlaylistId"},{playlist,"0x2d93afc74cfe7ce0"},
        {lobby,"0xbe6e03a0292da533"},{play_menu,"0x15b97d8cf426b333"},
        {play_menu,"0x9ae1e225e2dd2df4"},{play_menu,"0x2792b7f52ad7cc62"}}
    for _,item in ipairs(required) do
        if type((slot(item[1],item[2])))~="function" then
            once("install","not installed: "..item[2].." is unavailable");return false
        end
    end
    if type(constructor)~="function" or type(frontend)~="function" or party_id==nil then
        once("install","not installed: model, frontend or party ID is unavailable");return false
    end

    local function read(p)
        local ds=constructor(p);local get=member(ds,"GetValue")
        if type(get)~="function" then error("global model reader unavailable") end
        return get(ds,0)
    end
    local function write(p,value)
        if value==nil then return end
        local ds=constructor(p);local set=member(ds,"SetValue")
        if type(set)~="function" then error("global model writer unavailable") end
        set(ds,0,value)
    end

    local function publish(base)
        if base~=BASE or A.publishing or frontend()~=true then return end
        A.publishing=true
        local ok,why=pcall(function()
            local by_id,by_pair=catalogue.by_id,catalogue.by_pair
            for _,spec in ipairs(ROWS) do
                local source=by_id[spec.source]
                local current=by_id[spec.id]
                if type(source)~="table" or mine(source) or type(source.row)~="table"
                    or type(source.metadata)~="table" then
                    if mine(current) then
                        by_id[spec.id]=nil
                        local key=pair(current.category,current.playlist_index)
                        if by_pair[key]==current then by_pair[key]=nil end
                    end
                    once("row"..spec.id,"row "..spec.id.." waiting for the launcher's "..spec.source)
                elseif current~=nil and not mine(current) then
                    once("row"..spec.id,"row "..spec.id.." is taken by another entry; not added")
                else
                    local prefix=source.prefix
                    local n=read(prefix..".count")
                    if type(n)~="number" or n<0 or n>512 or n%1~=0 then error("invalid row count at "..tostring(prefix)) end
                    local at
                    for p=0,n-1 do
                        if read(prefix..".ID."..p)==spec.id then
                            if at~=nil then error("duplicate row "..spec.id) end
                            at=p
                        end
                    end
                    local card_ref=CARD_PREFIX..spec.id
                    local source_ref=source.row.playMenuRef
                    if source_ref==nil or source_ref==card_ref then error("source card unavailable") end
                    A.card_sources[card_ref]=source_ref;A.card_titles[card_ref]=TITLE
                    local fresh=at~=nil and current~=nil and current.prefix==prefix and current.playlist_index==at
                        and current.template_id==source.template_id and current.category==source.category
                        and read(prefix..".name."..at)==TITLE and read(prefix..".playMenuRef."..at)==card_ref
                    if not fresh then
                        local position=at or n
                        local row={}
                        for _,field in ipairs(FIELDS) do row[field]=source.row[field] end
                        row.ID=spec.id;row.index=position;row.name=TITLE;row.desc=DESC;row.playMenuRef=card_ref
                        row.mapName=source.row.mapName;row.image=IMAGE
                        local metadata=copy(source.metadata)
                        put(metadata,"ID",spec.id);put(metadata,"name",TITLE);put(metadata,"desc",DESC)
                        put(metadata,"playMenuRef",card_ref)
                        for _,field in ipairs(FIELDS) do
                            if field~="ID" then write(prefix.."."..field.."."..position,row[field]) end
                        end
                        write(prefix..".lumenLocalOwner."..position,OWNER)
                        write(prefix..".ID."..position,spec.id)
                        if position>=n then write(prefix..".count",position+1) end
                        if mine(current) then
                            local key=pair(current.category,current.playlist_index)
                            if by_pair[key]==current then by_pair[key]=nil end
                        end
                        local entry={id=spec.id,source_id=spec.source,menu_id=spec.source,template_id=source.template_id,
                            category=source.category,playlist_index=position,template_index=source.template_index,
                            source_category=source.source_category,prefix=prefix,row=row,metadata=metadata,
                            maps=source.maps,category_ref=OWNER}
                        by_id[spec.id]=entry
                        by_pair[pair(source.category,position)]=entry
                        if type(catalogue.unavailable_pairs)=="table" then
                            catalogue.unavailable_pairs[pair(source.category,position)]=nil
                        end
                        once("row"..spec.id,"row "..spec.id.." written at "..tostring(prefix).." #"..position
                            .." beside "..spec.source.." (template "..tostring(source.template_id)..")")
                    end
                end
            end
        end)
        A.publishing=false
        if not ok then once("publish","publish failed: "..tostring(why)) else A.logged.publish=nil end
    end
    A.publish=publish

    -- The launcher's map queries read data.records[row.id], which holds only
    -- its own IDs. During those calls our entry is shown with the source ID.
    local function shielded_pair(original)
        return function(category,index,...)
            local by_pair=catalogue.by_pair;local key=pair(category,index);local entry=by_pair[key]
            if not mine(entry) then return original(category,index,...) end
            local proxy=copy(entry);proxy.id=entry.source_id;by_pair[key]=proxy
            local result=pack(pcall(original,category,index,...))
            if catalogue.by_pair[key]==proxy then catalogue.by_pair[key]=entry end
            if not result[1] then error(result[2],0) end
            return unpack(result,2,result.n)
        end
    end
    local function shielded_id(original)
        return function(id,...)
            local by_id=catalogue.by_id;local entry=by_id[id]
            if not mine(entry) then return original(id,...) end
            local proxy=copy(entry);proxy.id=entry.source_id;by_id[id]=proxy
            local result=pack(pcall(original,id,...))
            if catalogue.by_id[id]==proxy then catalogue.by_id[id]=entry end
            if not result[1] then error(result[2],0) end
            return unpack(result,2,result.n)
        end
    end

    local function select_playlist(controller,id)
        local ds=path(rawget(G,"_DataSources"),"0xf71428806887f67d","0x1ccae3b6ef72f533","0xe14ec899fcdc838f")
        local set=member(ds,"SetValue")
        if type(set)~="function" then error("playlist selection source unavailable") end
        local party_set=slot(lobby,"0xbe6e03a0292da533")
        party_set(party_id,id)
        set(ds,controller,id)
    end

    -- The Ashwood card supplies artwork and other data; our private ref gives
    -- a view of it titled Blackwater Lake.
    hook(play_menu,"0x15b97d8cf426b333",function(original)
        return function(ref,...)
            local source_ref=A.card_sources[ref]
            if source_ref==nil then return original(ref,...) end
            local card=original(source_ref,...)
            if type(card)~="table" and type(card)~="userdata" then return card end
            return setmetatable({blackwater_lake_card=true,blackwater_lake_title=A.card_titles[ref]},
                {__index=function(_,key) return card[key] end})
        end
    end)
    hook(play_menu,"0x9ae1e225e2dd2df4",function(original)
        return function(card,...)
            if type(card)=="table" and rawget(card,"blackwater_lake_card")==true then return rawget(card,"blackwater_lake_title") or TITLE end
            return original(card,...)
        end
    end)
    hook(play_menu,"0x2792b7f52ad7cc62",function(original)
        return function(card,...)
            if type(card)=="table" and rawget(card,"blackwater_lake_card")==true then return DESC end
            return original(card,...)
        end
    end)

    hook(playlist,"DoPlaylistId",function(original)
        return function(id,...)
            local source=SOURCE[id]
            if not source or not mine(catalogue.by_id[id]) then
                if not (type(state.request)=="table") then pcall(clear_route,"start "..tostring(id)) end
                return original(id,...)
            end
            pcall(clear_route,"Blackwater start "..tostring(id))
            pcall(wrap_csm)
            local controller=state.scope or state.controller or 0
            local ok,why=pcall(select_playlist,controller,source)
            if not ok then once("start","start not redirected: "..tostring(why));return end
            local before=state.request
            local result=pack(original(source,...))
            local request=state.request
            if type(request)=="table" and request~=before and request.id==source then
                local changed,record=pcall(lake_record,request.record)
                if changed then
                    request.record=record;request.blackwater_lake=true;request.blackwater_row=id
                    log("start "..id.." -> launcher Ashwood "..source.." with POI "..POI)
                else log("start "..id.." left as plain Ashwood: "..tostring(record)) end
            else
                pcall(select_playlist,controller,id)
                log("start "..id.." was not scheduled by the launcher")
            end
            return unpack(result,1,result.n)
        end
    end)
    local function lake_row()
        local request=state.request
        if type(request)=="table" then
            if request.blackwater_lake==true then return ROW_OF[request.id],request.id,request end
            return
        end
        -- 1.1: the lobby of a saved lake match.
        local K1=rawget(G,"KRONOS_RETAIL_K1")
        local resume=type(K1)=="table" and rawget(K1,"nativeResume")
        if type(resume)=="table" and resume.bwl_lake==true and SAVE_ROWS[resume.gt] then
            return SAVE_ROWS[resume.gt],"saved "..resume.gt,{record={asset=resume.asset}}
        end
    end
    -- The lobby's game type, as the mode line reads it.
    local function lobby_gametype(controller)
        local conditions=rawget(G,"CONDITIONS")
        local online=slot(conditions,"0x112586a3f4fb490e")
        if type(online)=="function" then
            local ok,yes=pcall(online)
            if ok and yes then
                local ds=path(rawget(G,"DataSources"),"frontEnd","lobby","gameType")
                local get=member(ds,"GetValue")
                if type(get)=="function" then
                    local got,value=pcall(get,ds,controller)
                    if got then return value,"lobby" end
                end
            end
        end
        local current=slot(lobby,"0xcfc38819ea2193ba")
        if type(current)=="function" then
            local got,value=pcall(current)
            if got then return value,"current" end
        end
        return nil,"none"
    end
    local function start_type(value,request)
        local record=request.record
        local asset=type(record)=="table" and record.asset
        if value==nil or type(asset)~="string" then return false end
        if value==asset or tostring(value)==asset then return true end
        local push=type(C)=="table" and C.PushXHashAsset
        if type(push)=="function" then
            local ok,h=pcall(push,asset)
            if ok and h~=nil then
                if value==h or tostring(h)==tostring(value) then return true end
                local digits=string.match(string.lower(tostring(h)),"(%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x)$")
                if digits and string.sub(string.lower(tostring(value)),-#digits)==digits then return true end
            end
        end
        return false
    end
    if type((slot(play_menu,"0x38eb2c388629179b")))=="function" then
        hook(play_menu,"0x38eb2c388629179b",function(original)
            return function(controller,...)
                local row,source,request=lake_row()
                if row and start_type(lobby_gametype(controller),request) then
                    local get=slot(play_menu,"0x15b97d8cf426b333")
                    local card=type(get)=="function" and get(CARD_PREFIX..row)
                    if card~=nil then
                        once("lobbycard","lobby card titled "..TITLE.." for start "..tostring(source))
                        return card
                    end
                    once("lobbycard","lobby card for start "..tostring(source).." unavailable")
                else A.logged.lobbycard=nil end
                return original(controller,...)
            end
        end)
    else
        once("lobbyhook","lobby card query unavailable; the about-to-begin name stays the game's")
    end
    local mp=rawget(G,"MP")
    if type((slot(mp,"0xa781132808ca573a")))=="function" then
        hook(mp,"0xa781132808ca573a",function(original)
            return function(controller,...)
                local result=pack(original(controller,...))
                local row,source,request=lake_row()
                if row and start_type((lobby_gametype(controller)),request) and type(result[1])=="string" and result[1]~="" then
                    once("lobbyname","lobby map name "..TITLE.." for start "..tostring(source))
                    result[1]=TITLE
                end
                return unpack(result,1,result.n)
            end
        end)
    else
        once("lobbyname","lobby map name query unavailable")
    end
    -- The lobby card's picture: while our start runs and the card reads our
    -- name, the picture is the Blackwater pyramid (images/blackwater_lake_save.png).
    local function card_picture()
        if A.card_picture~=nil then return A.card_picture end
        local asset=rawget(G,"xhashasset") or (type(C)=="table" and C.PushXHashAsset)
        local register=rawget(G,"RegisterMaterial")
        if type(asset)~="function" or type(register)~="function" then
            once("lobbypicture","lobby card picture kept: image interface unavailable");return nil
        end
        local named,value=pcall(asset,IMAGE)
        if not named or value==nil then
            once("lobbypicture","lobby card picture kept: "..IMAGE.." not named: "..tostring(value));return nil
        end
        local made,why=pcall(register,value)
        if not made then
            once("lobbypicture","lobby card picture kept: "..IMAGE.." unavailable: "..tostring(why));return nil
        end
        A.card_picture=value
        return value
    end
    if type((slot(lobby,"0xd09afe8ce7a0ee8a")))=="function" then
        hook(lobby,"0xd09afe8ce7a0ee8a",function(original)
            return function(...)
                local result=pack(original(...))
                if result[1]==TITLE and lake_row() then
                    local picture=card_picture()
                    if picture~=nil then
                        result[2]=picture
                        if result.n<2 then result.n=2 end
                        once("lobbypicture","lobby card picture "..IMAGE)
                    end
                end
                return unpack(result,1,result.n)
            end
        end)
    else
        once("lobbypicture","lobby card picture query unavailable; the game's picture stays")
    end
    hook(playlist,"0x2d93afc74cfe7ce0",shielded_pair)
    for _,key in ipairs({"0x3ea93feae1aa4d9e","0xda449b9851cf679e"}) do
        if type((slot(playlist,key)))=="function" then hook(playlist,key,shielded_id) end
    end
    hook(lobby,"0x10ee58fa8f81e28a",function(original)
        return function(base,...)
            local result=pack(original(base,...))
            publish(base)
            return unpack(result,1,result.n)
        end
    end)
    local utils=rawget(G,"PlaylistUtils")
    if type((slot(utils,"0xeda10385e76d30fe")))=="function" then
        hook(utils,"0xeda10385e76d30fe",function(original)
            return function(...)
                local result=pack(original(...))
                publish(BASE)
                return unpack(result,1,result.n)
            end
        end)
    end
    -- Squad rows (Rex Arena 0.6.5): when the party setting changes, the
    -- launcher re-makes its own rows from another template just before the map
    -- list is built; ours are re-made before the list and, if the launcher's
    -- rows changed while it was built, the list is built again.
    local function menu_templates()
        local key=""
        for _,spec in ipairs(ROWS) do
            local source=catalogue.by_id[spec.source]
            key=key..tostring(type(source)=="table" and source.template_id or "none")..";"
        end
        return key
    end
    if type((slot(lobby,"0x0abec982187838da")))=="function" then
        hook(lobby,"0x0abec982187838da",function(original)
            return function(...)
                local args=pack(...)
                publish(BASE)
                local before=menu_templates()
                local result=pack(original(unpack(args,1,args.n)))
                local after=menu_templates()
                if after~=before then
                    publish(BASE)
                    once("squadlist","map list built again: the launcher's rows changed template ("..before.." -> "..after..")")
                    result=pack(original(unpack(args,1,args.n)))
                end
                return unpack(result,1,result.n)
            end
        end)
    else
        once("squadlist","map list query unavailable; the squad rows follow the launcher on category refresh only")
    end
    A.installed=true
    log(A.version.." installed on launcher "..tostring(rawget(state,"version")))
    publish(BASE)
    return true
end
A.install=install

local function try_install()
    local ok,result=pcall(install)
    if not ok then once("install","install failed: "..tostring(result));return false end
    return result
end
A.try_install=try_install

local K=rawget(G,"KRONOS")
if type(K)=="table" and type(K.onRequire)=="function" then
    K.onRequire(function()
        if not A.loading_hooked then pcall(hook_loading_name) end
        if not A.map_lookup_hooked then pcall(hook_map_lookup) end
        pcall(hook_hud)
        pcall(wrap_csm)
        pcall(wrap_csm_save)
        pcall(install_saves)
        if not A.installed then try_install() end
    end)
end
if not try_install() then once("wait","waiting for the Kronos launcher") end
end
