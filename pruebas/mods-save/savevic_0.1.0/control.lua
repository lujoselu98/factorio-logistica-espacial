-- Runs the first steps of the victory plan on the user's save in --benchmark mode (the save is never written).
-- At the start it makes the changes of the guide, as the player would:
--  1. ship "aquilo": its active request group also asks carbon-fiber 1000 from Gleba (and, from plan C on, superconductor 2500);
--     a new group asks the Victory Ship parts from Aquilo (railgun-turret 6, fusion-reactor 2, fusion-generator 8,
--     fusion-power-cell 100, fluoroketone-cold-barrel 30).
--  2. plan A only: ship "Aquilo 2" gets its Aquilo groups switched on and its pause removed.
--  3. Aquilo: the railgun turret, fusion reactor and fusion generator machines lose their circuit condition, and get it back
--     once they have made 6, 2 and 8 (from plan G on: normal quality, and the 8 quality modules of the railgun machine come out).
--     CRYO_OFF: the 4 cryogenic science plants stop (plan G: until the parts are made; plan H: until the end).
--  4. Nauvis landing pad: a new request group for the same parts (plan E instead hands them from ship to ship).
--  5. From plan D on: a new platform at Nauvis with the guide's Victory Ship blueprint as ghosts, built by the real game.
-- Every minute it writes Aquilo stock, part production, Aquilo power and water, and the state of the new ship.
-- VICDIAG lines (every minute and at each state change of the new ship): modules placed, quality of what was built,
-- fusion cells in the hub and the reactors, and cells burnt on the ship.
-- vic_bp.lua holds the blueprint published on the page (docs/bp/nave-victoria.txt), with the ammo targets already divided by 5,
-- so lower_targets changes nothing. Run H (savevic_H_pagina.txt) used the blueprint with Nilaus's targets and LOW = 5;
-- run H2 (savevic_H2_calidad_y_pilas.txt) used this one.
local OUT = "savevic.txt"
local VARIANT = "H"  -- plan G, cryogenic science stays off until the victory
local CRYO_OFF = true  -- the player stops the 4 cryogenic science plants until the parts are made
local LOW = 5  -- ammo targets of the Victory Ship divided by this
local VIC_BP = require("vic_bp")
local function P(s) helpers.write_file(OUT, s .. "\n", true) end
local st = {start = nil, made0 = {}, stopped = {}}
local PARTS = {["railgun-turret"] = 6, ["fusion-reactor"] = 2, ["fusion-generator"] = 8, ["fusion-power-cell"] = 100, ["fluoroketone-cold-barrel"] = 30}
local function filt(name, n, from) return {value = {type = "item", name = name, quality = "normal", comparator = "="}, min = n, import_from = from} end
local function add_group(sections, label, list, from)
  local sec = sections.add_section()
  local i = 1
  for name, n in pairs(list) do sec.set_slot(i, filt(name, n, from)); i = i + 1 end
  sec.active = true
  return sec
end
local function pf_by_name(n) for _, p in pairs(game.forces.player.platforms) do if p.name == n then return p end end end
local function netc(surface, item)
  local t = 0
  for _, n in pairs(game.forces.player.logistic_networks[surface] or {}) do t = t + n.get_item_count(item) end
  return t
end
local function made(surface, item) return game.forces.player.get_item_production_statistics(surface).get_input_count(item) end
local function made_normal(surface, item)
  local fs = game.forces.player.get_item_production_statistics(surface)
  local ok, v = pcall(function() return fs.get_input_count({name = item, quality = "normal"}) end)
  if ok then return v end
  return fs.get_input_count(item)
end
local SN = {} for k, v in pairs(defines.space_platform_state) do SN[v] = k end

local function apply()
  local f = game.forces.player
  local a = pf_by_name("aquilo"); local a2 = pf_by_name("Aquilo 2")
  -- 1
  local secs = a.hub.get_logistic_sections()
  local last
  for _, sec in pairs(secs.sections) do if sec.active and sec.filters_count > 0 then last = sec end end
  last.set_slot(last.filters_count + 1, filt("carbon-fiber", 1000, "gleba"))
  if VARIANT ~= "A" and VARIANT ~= "B" then
    for i, x in pairs(last.filters) do
      if x.value and x.value.name == "superconductor" then x.min = 2500; last.set_slot(i, x); P("   (variant C) superconductor request on ship aquilo raised to 2500") end
    end
  end
  add_group(secs, "parts", PARTS, "aquilo")
  P("1. ship aquilo: carbon-fiber 1000 from gleba added; parts group from aquilo added")
  -- 2
  if VARIANT ~= "A" then P("2. ship Aquilo 2 left paused at Nauvis") goto skip2 end
  do
  local on = {}
  for _, sec in pairs(a2.hub.get_logistic_sections().sections) do
    if sec.group and (sec.group:find("planet=fulgora%]%[virtual%-signal=right%-arrow%]%[planet=aquilo") or sec.group:find("planet=gleba%]%[virtual%-signal=right%-arrow%]%[planet=aquilo")) then sec.active = true; on[#on + 1] = sec.group end
  end
  local ga, gt = 0, 0
  for _, tu in pairs(a2.surface.find_entities_filtered{name = "gun-turret"}) do gt = gt + 1; ga = ga + tu.get_item_count("firearm-magazine") end
  P("   Aquilo 2 before leaving: " .. gt .. " gun turrets holding " .. ga .. " magazines; hub magazines " .. a2.hub.get_item_count("firearm-magazine"))
  a2.paused = false
  P("2. ship Aquilo 2: switched on " .. table.concat(on, " | ") .. "; unpaused")
  end
  ::skip2::
  -- 3
  for _, e in pairs(game.surfaces.aquilo.find_entities_filtered{type = "assembling-machine"}) do
    local r = e.get_recipe()
    if r and (r.name == "railgun-turret" or r.name == "fusion-reactor" or r.name == "fusion-generator") then
      local cb = e.get_control_behavior(); if cb then cb.circuit_enable_disable = false end
      if r.name == "railgun-turret" then
        local mi = e.get_module_inventory(); local n = mi and mi.get_item_count() or 0
        if mi then mi.clear() end
        P("3b. railgun turret machine: " .. n .. " quality modules taken out")
      end
      st.made0[r.name] = made_normal("aquilo", r.name)
      P("3. Aquilo machine " .. r.name .. " @" .. e.position.x .. "," .. e.position.y .. ": circuit condition removed")
    end
  end
  if CRYO_OFF then
    st.cryo = {}
    for _, e in pairs(game.surfaces.aquilo.find_entities_filtered{type = "assembling-machine"}) do
      local r = e.get_recipe()
      if r and r.name == "cryogenic-science-pack" then e.disabled_by_script = true; st.cryo[#st.cryo + 1] = e end
    end
    P("3c. " .. #st.cryo .. " cryogenic science plants stopped until the parts are made")
  end
  -- 4
  local pad = game.surfaces.nauvis.find_entities_filtered{name = "cargo-landing-pad"}[1]
  add_group(pad.get_logistic_sections(), "parts", PARTS, "aquilo")
  P("4. Nauvis landing pad: parts group from aquilo added")
  st.nv0 = {}
  for _, it in pairs({"space-platform-foundation", "gun-turret", "rocket-turret", "asteroid-collector", "thruster", "crusher"}) do st.nv0[it] = made("nauvis", it) end
  -- 5 (plan D): new platform at Nauvis with the guide's Victory Ship blueprint pasted as ghosts
  if VARIANT == "D" or VARIANT == "G" or VARIANT == "H" then
    local pf = f.create_space_platform{name = "Victoria", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
    pf.apply_starter_pack()
    st.vic = pf
    local inv = game.create_inventory(1); local stack = inv[1]
    P("5. Victoria platform created at Nauvis; blueprint import=" .. stack.import_stack(VIC_BP))
    local hp = {x = 0, y = 0}
    for _, be in pairs(stack.get_blueprint_entities() or {}) do if be.name == "space-platform-hub" then hp = be.position end end
    local hubpos = pf.hub.position
    stack.build_blueprint{surface = pf.surface, force = f, position = {hubpos.x - hp.x, hubpos.y - hp.y}}
    inv.destroy()
    pf.hub.request_missing_construction_materials = true
    local has = false
    for _, sec in pairs(pf.hub.get_logistic_sections().sections) do for _, x in pairs(sec.filters) do if x.value and x.value.name == "fusion-power-cell" then has = true; sec.active = true end end end
    if not has then add_group(pf.hub.get_logistic_sections(), "cells", {["fusion-power-cell"] = 50}, "nauvis"); P("   hub had no fusion cell request after the paste; added") end
    local green = {type = "circuit", compare_type = "and", condition = {first_signal = {type = "virtual", name = "signal-green"}, comparator = ">", constant = 0}}
    pf.schedule = {current = 1, records = {
      {station = "nauvis", wait_conditions = {{type = "all_requests_satisfied", compare_type = "and"}, green, {type = "time", compare_type = "and", ticks = 1800}}},
      {station = "gleba", allows_unloading = false},
      {station = "aquilo", wait_conditions = {{type = "all_requests_satisfied", compare_type = "and"}, green}, allows_unloading = false},
      {station = "solar-system-edge", wait_conditions = {{type = "time", compare_type = "and", ticks = 1800}}}}}
    pf.paused = false
    st.low_done = false
    P(string.format("   ghosts: %d entities, %d tiles; schedule nauvis-gleba-aquilo-solar-system-edge", pf.surface.count_entities_filtered{type = "entity-ghost"}, pf.surface.count_entities_filtered{type = "tile-ghost"}))
  end
end
local function lower_targets(pf)
  for _, cc in pairs(pf.surface.find_entities_filtered{name = "constant-combinator"}) do
    local cb = cc.get_control_behavior()
    for _, sec in pairs(cb.sections) do
      for i, fl in pairs(sec.filters) do
        if fl.value and (fl.value.name == "piercing-rounds-magazine" or fl.value.name == "explosive-rocket" or fl.value.name == "railgun-ammo") and fl.min >= 1500 then
          fl.min = math.floor(fl.min / LOW); sec.set_slot(i, fl); st.low_done = true
        end
      end
    end
  end
end
script.on_event(defines.events.on_rocket_launched, function(e)
  if e.rocket_silo and e.rocket_silo.valid and e.rocket_silo.surface.name == "nauvis" then st.launches = (st.launches or 0) + 1 end
end)
-- Extra check (run ft27): module insert plans, quality of what was built, fusion cells in hub and reactors, cells burnt.
local function vic_diag(pf)
  local s2 = pf.surface
  local proxies = s2.count_entities_filtered{type = "item-request-proxy"}
  local mods = {}
  for _, e in pairs(s2.find_entities_filtered{type = {"assembling-machine", "furnace", "beacon"}}) do
    local mi = e.get_module_inventory()
    if mi then for _, c in pairs(mi.get_contents()) do local k = c.name .. "/" .. (c.quality or "normal"); mods[k] = (mods[k] or 0) + c.count end end
  end
  local ml = {} for k, v in pairs(mods) do ml[#ml + 1] = k .. "=" .. v end table.sort(ml)
  local q = {}
  for _, e in pairs(s2.find_entities_filtered{type = {"asteroid-collector", "railgun-turret", "fusion-reactor", "fusion-generator", "thruster", "ammo-turret"}}) do
    local k = e.name .. "/" .. e.quality.name; q[k] = (q[k] or 0) + 1
  end
  local ql = {} for k, v in pairs(q) do ql[#ql + 1] = k .. "=" .. v end table.sort(ql)
  local fuel, burning = {}, 0
  for _, r in pairs(s2.find_entities_filtered{name = "fusion-reactor"}) do
    local fi = r.get_fuel_inventory(); fuel[#fuel + 1] = tostring(fi and fi.get_item_count("fusion-power-cell") or "?")
    if r.burner then burning = burning + r.burner.remaining_burning_fuel end
  end
  local fs = game.forces.player.get_item_production_statistics(s2)
  return string.format("      VICDIAG item-request-proxies %d | modules in ship %s | built quality %s | hub cells %d barrels %d | reactor fuel slots %s, burning %.1f GJ | cells consumed on ship %d",
    proxies, table.concat(ml, " "), table.concat(ql, " "), pf.hub.get_item_count("fusion-power-cell"), pf.hub.get_item_count("fluoroketone-cold-barrel"),
    table.concat(fuel, "/"), burning / 1e9, fs.get_output_count("fusion-power-cell"))
end
script.on_event(defines.events.on_space_platform_changed_state, function(e)
  if st.vic and e.platform == st.vic then
    local lv = e.platform.last_visited_space_location
    P(string.format("   Victoria state at min %.1f: %s (location %s, last visited %s) | game.finished=%s", (game.tick - st.start) / 3600, tostring(SN[e.platform.state]), tostring(e.platform.space_location and e.platform.space_location.name), tostring(lv and lv.name), tostring(game.finished)))
    if e.platform.valid and e.platform.hub then P(vic_diag(e.platform)) end
  end
end)

local function aquilo_diag(m)
  local fs = game.forces.player.get_item_production_statistics("aquilo")
  local ff = game.forces.player.get_fluid_production_statistics("aquilo")
  local d = {}
  for _, x in pairs({{fs, "ice"}, {fs, "lithium-plate"}, {fs, "cryogenic-science-pack"}, {fs, "rocket-fuel"}, {fs, "solid-fuel"}, {ff, "water"}, {ff, "steam"}, {ff, "ammonia"}, {ff, "fluoroketone-cold"}}) do
    local i, o = x[1].get_input_count(x[2]), x[1].get_output_count(x[2])
    local k = "d_" .. x[2]; local prev = st[k] or {i, o}
    d[#d + 1] = string.format("%s +%d/-%d", x[2], i - prev[1], o - prev[2]); st[k] = {i, o}
  end
  local stc = {}
  for _, e in pairs(game.surfaces.aquilo.find_entities_filtered{type = {"assembling-machine", "furnace", "roboport"}}) do
    local nm = "?" for kk, v in pairs(defines.entity_status) do if v == e.status then nm = kk end end
    if nm == "no_power" or nm == "low_power" then stc[e.type .. ":" .. nm] = (stc[e.type .. ":" .. nm] or 0) + 1 end
  end
  local pw = {} for k, v in pairs(stc) do pw[#pw + 1] = k .. "=" .. v end
  local pole = game.surfaces.aquilo.find_entities_filtered{type = "electric-pole", limit = 1}[1]
  local es = pole.electric_network_statistics
  local gen = es.get_flow_count{name = "steam-turbine", category = "output", precision_index = defines.flow_precision_index.one_minute, count = false} * 60 / 1e6
  local use = 0 for name, _ in pairs(es.input_counts) do use = use + es.get_flow_count{name = name, category = "input", precision_index = defines.flow_precision_index.one_minute, count = false} * 60 / 1e6 end
  P(string.format("      AQUILO min %d: turbines %.1f MW, machines %.1f MW | %s | power problems: %s", m, gen, use, table.concat(d, " | "), #pw > 0 and table.concat(pw, " ") or "none"))
end
local function stop_done()
  for _, e in pairs(game.surfaces.aquilo.find_entities_filtered{type = "assembling-machine"}) do
    local r = e.get_recipe()
    if r and st.made0[r.name] and not st.stopped[r.name] and made_normal("aquilo", r.name) - st.made0[r.name] >= PARTS[r.name] then
      local cb = e.get_control_behavior(); if cb then cb.circuit_enable_disable = true end
      st.stopped[r.name] = game.tick
      P(string.format("   %s: %d normal made after %.0f min; circuit condition back on (machine stops)", r.name, PARTS[r.name], (game.tick - st.start) / 3600))
    end
  end
end

script.on_event(defines.events.on_tick, function(ev)
  if not st.start then st.start = ev.tick; apply() ; return end
  if (ev.tick - st.start) % 600 == 0 then stop_done() end
  if (ev.tick - st.start) % 3600 == 0 then
    local m = (ev.tick - st.start) / 3600
    local ln = string.format("min %3d | Aquilo net SC %d CF %d Ho %d LiPl %d QP %d rail %d reac %d gen %d cells %d | QP made %d",
      m, netc("aquilo", "superconductor"), netc("aquilo", "carbon-fiber"), netc("aquilo", "holmium-plate"), netc("aquilo", "lithium-plate"),
      netc("aquilo", "quantum-processor"), netc("aquilo", "railgun-turret"), netc("aquilo", "fusion-reactor"), netc("aquilo", "fusion-generator"), netc("aquilo", "fusion-power-cell"),
      made("aquilo", "quantum-processor"))
    ln = ln .. string.format(" | Nauvis net rail %d reac %d gen %d cells %d barrels %d", netc("nauvis", "railgun-turret"), netc("nauvis", "fusion-reactor"), netc("nauvis", "fusion-generator"), netc("nauvis", "fusion-power-cell"), netc("nauvis", "fluoroketone-cold-barrel"))
    P(ln)
    aquilo_diag(m)
    if VARIANT ~= "H" and CRYO_OFF and st.cryo and not st.cryo_on and st.stopped["railgun-turret"] and st.stopped["fusion-reactor"] and st.stopped["fusion-generator"] then
      for _, e in pairs(st.cryo) do if e.valid then e.disabled_by_script = false end end
      st.cryo_on = m; P("   cryogenic science plants started again at min " .. m)
    end
    if st.vic then
      local pf = st.vic
      if not pf.valid then
        if not st.vicgone then st.vicgone = m; P("      Victoria NO LONGER EXISTS at min " .. m) end
      else
        local s2 = pf.surface
        if not st.low_done and s2.count_entities_filtered{name = "constant-combinator"} >= 2 then lower_targets(pf); if st.low_done then P("      Victoria: ammo targets divided by " .. LOW .. " in its constant combinator") end end
        local ghosts = s2.count_entities_filtered{type = "entity-ghost"}
        local tg = s2.count_entities_filtered{type = "tile-ghost"}
        if ghosts + tg == 0 and not st.built then st.built = m; P("      Victoria fully built at min " .. m) end
        local wanted = {}
        for _, g in pairs(s2.find_entities_filtered{type = "entity-ghost"}) do wanted[g.ghost_name] = (wanted[g.ghost_name] or 0) + 1 end
        local top = {} for k, v in pairs(wanted) do top[#top + 1] = k .. "=" .. v end
        table.sort(top)
        local gen = 0
        for _, g in pairs(s2.find_entities_filtered{name = "fusion-generator"}) do if g.status == defines.entity_status.working then gen = gen + 1 end end
        local nvm = {} for it, v0 in pairs(st.nv0) do local d = made("nauvis", it) - v0; if d > 0 then nvm[#nvm + 1] = it .. "+" .. d end end
        P("      Nauvis made since start: " .. table.concat(nvm, " "))
        P(string.format("      Victoria %-20s %-24s ghosts %d tiles %d | rockets launched on Nauvis %d | fusion generators working %d | game.finished=%s | missing: %s",
          tostring(SN[pf.state]), tostring(pf.space_location and pf.space_location.name or (pf.space_connection and pf.space_connection.name)), ghosts, tg, st.launches or 0, gen, tostring(game.finished), table.concat(top, " "):sub(1, 300)))
        P(vic_diag(pf))
      end
    end
    for _, n in pairs({"aquilo", "Aquilo 2"}) do
      local p = pf_by_name(n)
      if not p then
        if not st["gone" .. n] then st["gone" .. n] = m; P("      " .. n .. " NO LONGER EXISTS (destroyed) at min " .. m) end
        goto continue
      end
      local h = p.hub
      P(string.format("      %-9s %-20s %-24s hub SC %d CF %d Ho %d rail %d reac %d gen %d cells %d", n, tostring(SN[p.state]), tostring(p.space_location and p.space_location.name or (p.space_connection and p.space_connection.name)),
        h.get_item_count("superconductor"), h.get_item_count("carbon-fiber"), h.get_item_count("holmium-plate"), h.get_item_count("railgun-turret"), h.get_item_count("fusion-reactor"), h.get_item_count("fusion-generator"), h.get_item_count("fusion-power-cell")))
      ::continue::
    end
  end
end)
