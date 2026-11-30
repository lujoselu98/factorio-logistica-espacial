local bps = require("bp")
local out = {}
local function P(s) out[#out + 1] = s end
local arg = script.test_arg or "nave_ciencia_gleba_fulgora:full"
local key, mode = arg:match("^(.-):(.*)$")
local function flush() helpers.write_file("t4_" .. key .. "_" .. mode .. ".txt", table.concat(out, "\n") .. "\n") end
local function finish(ok) flush(); script.finish_test(ok) end
local st = {last = ""}
local SN = {}; for k, v in pairs(defines.space_platform_state) do SN[v] = k end
local function revive_all(s)
  for _, g in pairs(s.find_entities_filtered{type = "tile-ghost"}) do if g.valid then g.revive() end end
  for _, g in pairs(s.find_entities_filtered{type = "entity-ghost"}) do if g.valid then g.revive() end end
end
local function fill(pf)
  local s = pf.surface
  if mode ~= "real" then for _, t in pairs(s.find_entities_filtered{name = "thruster"}) do t.insert_fluid{name = "thruster-fuel", amount = 1000}; t.insert_fluid{name = "thruster-oxidizer", amount = 1000} end end
  local r = {}
  local tanks = (mode == "real" and st.filled) and {} or s.find_entities_filtered{name = "storage-tank"}
  st.filled = true
  for _, t in pairs(tanks) do
    local have = t.get_fluid_contents(); local nm = next(have)
    if not nm then nm = (t.position.y > 10) and ((t.position.x < 0) and st.left or st.right) or "water" end
    if #s.find_entities_filtered{name = "thruster"} == 7 and t.position.y < 25 then nm = "water" end
    local a = t.insert_fluid{name = nm, amount = 25000}
    r[#r + 1] = nm .. "@" .. t.position.x .. "," .. t.position.y .. "+" .. math.floor(a)
  end
  local hub = pf.hub
  local am = hub.get_item_count("firearm-magazine"); if am < 600 then hub.insert{name = "firearm-magazine", count = 600 - am} end
  return table.concat(r, " ")
end
local function status(pf, tick)
  local hub = pf.hub
  local sch = pf.get_schedule()
  local recs = {}
  for i = 1, sch.get_record_count() do local r = sch.get_record({schedule_index = i}); recs[#recs + 1] = (r.station or "?") .. (r.temporary and "*" or "") end
  local loc = pf.space_location and pf.space_location.name or (pf.space_connection and ("en ruta " .. pf.space_connection.name) or "?")
  local g = hub.get_signal({type = "virtual", name = "signal-green"}, defines.wire_connector_id.circuit_red) or 0
  local fu, ox = 0, 0
  for _, tk in pairs(pf.surface.find_entities_filtered{name = "storage-tank"}) do local c = tk.get_fluid_contents(); fu = fu + (c["thruster-fuel"] or 0); ox = ox + (c["thruster-oxidizer"] or 0) end
  local chunks = hub.get_item_count("metallic-asteroid-chunk") + hub.get_item_count("carbonic-asteroid-chunk") + hub.get_item_count("oxide-asteroid-chunk")
  return "fuel=" .. math.floor(fu) .. " ox=" .. math.floor(ox) .. " ammo=" .. hub.get_item_count("firearm-magazine") .. " chunks=" .. chunks .. " state=" .. tostring(SN[pf.state]) .. " loc=" .. loc .. " current=" .. tostring(sch.current) .. " records=[" .. table.concat(recs, ",") .. "] green=" .. g .. " agri=" .. hub.get_item_count("agricultural-science-pack") .. " em=" .. hub.get_item_count("electromagnetic-science-pack") .. " spoilage=" .. hub.get_item_count("spoilage") .. " speed=" .. string.format("%.1f", (pf.speed or 0) * 60)
end
script.on_event(defines.events.on_tick, function(e)
  local ok, err = pcall(function()
    local t = e.tick
    if t == 2 then
      P("== " .. arg)
      local pf = game.forces.player.create_space_platform{name = "test", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      game.forces.player.research_all_technologies()
      pf.apply_starter_pack(); st.pf = pf
    elseif t == 10 then
      local inv = game.create_inventory(1); local stack = inv[1]; stack.import_stack(bps[key])
      stack.build_blueprint{surface = st.pf.surface, force = "player", position = {0, 0}, build_mode = defines.build_mode.forced}
    elseif t > 10 and t < 120 then revive_all(st.pf.surface)
    elseif t == 120 then
      local pf = st.pf; local s = pf.surface
      for _, x in pairs(s.find_entities_filtered{force = "player"}) do x.destructible = false end
      local np = 0
      for _, x in pairs(s.find_entities_filtered{type = "item-request-proxy"}) do x.destroy(); np = np + 1 end
      P("item request proxies removed: " .. np)
      st.left = "thruster-fuel"; st.right = "thruster-oxidizer"
      P("fill: " .. fill(pf))
      local secs = pf.hub.get_logistic_sections()
      for i, sec in pairs(secs.sections) do
        local is_spoil = false
        for _, x in pairs(sec.filters) do if x.value and x.value.name == "spoilage" then is_spoil = true end end
        if not sec.active and not (mode == "nospoil" and is_spoil) then sec.active = true end
        local fl = {}
        for _, x in pairs(sec.filters) do if x.value then fl[#fl + 1] = x.value.name .. "=" .. tostring(x.min) .. (x.import_from and ("<" .. x.import_from.name) or "<ANY") end end
        P("  section " .. i .. " [" .. sec.group .. "] active=" .. tostring(sec.active) .. " " .. table.concat(fl, " "):sub(1, 300))
      end
      local hub = pf.hub
      if mode == "real" and key:find("ciencia_gleba") then hub.insert{name = "electromagnetic-science-pack", count = 4000} end
      if mode ~= "empty" and mode ~= "real" then hub.insert{name = "agricultural-science-pack", count = 1000}; hub.insert{name = "electromagnetic-science-pack", count = 4000} end
      if mode == "noagri" then hub.remove_item{name = "agricultural-science-pack", count = 1000} end
      if mode == "noem" then hub.remove_item{name = "electromagnetic-science-pack", count = 4000} end
      pf.paused = false
      P("t=" .. t .. " start: " .. status(pf, t))
    elseif t > 120 then
      local pf = st.pf
      if t % 300 == 0 then fill(pf) end
      local sch = pf.get_schedule()
      local sig = tostring(SN[pf.state]) .. "|" .. tostring(pf.space_location and pf.space_location.name) .. "|" .. tostring(sch.current) .. "|" .. sch.get_record_count()
      if sig ~= st.last then st.last = sig; P("t=" .. t .. " (" .. string.format("%.0f", (t - 120) / 60) .. " s) " .. status(pf, t)); flush() end
      if t % 1800 == 0 then P("t=" .. t .. " ... " .. status(pf, t)) end
      if (mode == "full" or mode == "nospoil") and t == 3000 then P(">>> quito la ciencia agricola"); pf.hub.remove_item{name = "agricultural-science-pack", count = 1000} end
      if (mode == "full" or mode == "nospoil") and t == 20000 then P(">>> quito tambien la electromagnetica"); pf.hub.remove_item{name = "electromagnetic-science-pack", count = 4000} end
    end
  end)
  if not ok then P("ERROR " .. tostring(err)); finish(false) end
end)
