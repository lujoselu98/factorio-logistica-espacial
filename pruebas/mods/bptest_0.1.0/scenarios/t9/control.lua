-- t9: a ship flies from Aquilo orbit to the solar system edge with real asteroids,
-- with the weapon research of the save of 6 December 2026.
-- Tags (in --test-arg): "victory" (Nilaus Victory Ship) or "corvette" (the user's Aquilo ship, as built in the save).
-- "huge": rocket turrets also shoot targets outside their priority list (huge asteroids).
-- "rp": 200 repair packs in the hub. "sN": the ship waits N x 10 s more at Aquilo (other asteroid luck).
local bps = require("bp")
local RES = require("research")
local tag = script.test_arg or "victory"
local SHIP = tag:find("corvette") and "corvette" or "victory"
-- "victoria": the Victory Ship blueprint of the guide (solar panels, barrel request and fusion cell request already in it)
-- "victorianilaus": the same blueprint with the ammo targets of Nilaus (3000/2000/1500), used with lowN
local BPKEY = tag:find("victorianilaus") and "victorianilaus" or (tag:find("victoria") and "victoria" or SHIP)
local out = {}
local function P(s) out[#out + 1] = s end
local function flush() helpers.write_file("t9_" .. tag .. ".txt", table.concat(out, "\n") .. "\n") end
local st = {deaths = {}, kills = {}, dead_hub = false}
local SN = {} for k, v in pairs(defines.space_platform_state) do SN[v] = k end

-- Values read from the save with a read-only mod (savefin2.txt)
local SAVE_MOD = {
  ammo = {bullet = 1.8, rocket = 3.8, railgun = 1.2},
  speed = {bullet = 1.5, rocket = 3.4, railgun = 0.45},
  turret = {["gun-turret"] = 1.8, ["rocket-turret"] = 0, ["railgun-turret"] = 0},
}
local SAVE_PROD = {["metallic-asteroid-crushing"] = 0.5, ["carbonic-asteroid-crushing"] = 0.5, ["oxide-asteroid-crushing"] = 0.5,
  ["advanced-metallic-asteroid-crushing"] = 0.5, ["advanced-carbonic-asteroid-crushing"] = 0.5, ["advanced-oxide-asteroid-crushing"] = 0.5,
  ["steel-plate"] = 0.6, ["casting-steel"] = 0.6, ["rocket-fuel"] = 0.5}

local HUB = {
  corvette = {["repair-pack"] = 146, ["rocket"] = 217, ["firearm-magazine"] = 104, ["uranium-fuel-cell"] = 50},
  victory = {["fusion-power-cell"] = 50, ["fluoroketone-cold-barrel"] = 100},
}

local function count(t, k, n) t[k] = (t[k] or 0) + n end
local function revive_all(s)
  local n = 0
  for _, g in pairs(s.find_entities_filtered{type = "tile-ghost"}) do if g.valid and g.revive() then n = n + 1 end end
  for _, g in pairs(s.find_entities_filtered{type = "entity-ghost"}) do if g.valid and g.revive() then n = n + 1 end end
  return n
end
local function fulfil(s)
  local n = 0
  for _, pr in pairs(s.find_entities_filtered{type = "item-request-proxy"}) do
    local tg = pr.proxy_target
    for _, plan in pairs(pr.insert_plan or {}) do
      for _, pos in pairs(plan.items.in_inventory or {}) do
        local inv = tg.get_inventory(pos.inventory)
        if inv then inv[pos.stack + 1].set_stack{name = plan.id.name, quality = plan.id.quality or "normal", count = pos.count or 1}; n = n + 1 end
      end
    end
    if pr.valid then pr.destroy() end
  end
  return n
end
local function set_research(f)
  for name, v in pairs(RES) do
    local t = f.technologies[name]
    if t then
      if v[1] then t.researched = true else t.level = v[2] end
    end
  end
  for k, v in pairs(SAVE_MOD.ammo) do f.set_ammo_damage_modifier(k, v) end
  for k, v in pairs(SAVE_MOD.speed) do f.set_gun_speed_modifier(k, v) end
  for k, v in pairs(SAVE_MOD.turret) do f.set_turret_attack_modifier(k, v) end
  for k, v in pairs(SAVE_PROD) do if f.recipes[k] then f.recipes[k].productivity_bonus = v end end
  P(string.format("research: ammo bullet %.2f rocket %.2f railgun %.2f | speed bullet %.2f rocket %.2f railgun %.2f | turret gun %.2f | asteroid crushing prod %.2f",
    f.get_ammo_damage_modifier("bullet"), f.get_ammo_damage_modifier("rocket"), f.get_ammo_damage_modifier("railgun"),
    f.get_gun_speed_modifier("bullet"), f.get_gun_speed_modifier("rocket"), f.get_gun_speed_modifier("railgun"),
    f.get_turret_attack_modifier("gun-turret"), f.recipes["metallic-asteroid-crushing"].productivity_bonus))
end
local function ammo_line(s, hub)
  local parts = {}
  for _, n in pairs({"firearm-magazine", "piercing-rounds-magazine", "rocket", "explosive-rocket", "railgun-ammo"}) do
    local inturret, empty, total = 0, 0, 0
    for _, tu in pairs(s.find_entities_filtered{type = "ammo-turret"}) do
      local c = tu.get_item_count(n)
      inturret = inturret + c
    end
    local h = hub.get_item_count(n)
    if inturret + h > 0 then parts[#parts + 1] = n .. " turrets/hub " .. inturret .. "/" .. h end
  end
  local emptyt = {}
  for _, tu in pairs(s.find_entities_filtered{type = "ammo-turret"}) do
    local inv = tu.get_inventory(defines.inventory.turret_ammo)
    if inv and inv.is_empty() then count(emptyt, tu.name, 1) end
  end
  local e = {} for k, v in pairs(emptyt) do e[#e + 1] = k .. "=" .. v end
  return table.concat(parts, " | ") .. " | empty turrets: " .. (#e > 0 and table.concat(e, " ") or "none")
end
local function deaths_line(t)
  local o = {} for k, v in pairs(t) do o[#o + 1] = k .. "=" .. v end
  table.sort(o)
  return #o > 0 and table.concat(o, " ") or "none"
end

script.on_event(defines.events.on_entity_died, function(e)
  local ent = e.entity
  if ent.type == "asteroid" then count(st.kills, ent.name, 1) return end
  if not (st.pf and st.pf.valid and st.pf.surface and ent.surface == st.pf.surface) then return end
  if ent.force.name ~= "player" then return end
  count(st.deaths, ent.name, 1)
  if ent.name == "space-platform-hub" then
    st.dead_hub = true
    P(string.format("PLATFORM DESTROYED t=%d (%.1f min after leaving Aquilo) at %.1f %% of the route", game.tick, st.left and (game.tick - st.left) / 3600 or -1, 100 * (st.dist or 0)))
  end
end)

script.on_event(defines.events.on_space_platform_changed_state, function(e)
  local pf = e.platform
  if not (st.pf and pf == st.pf) then return end
  P(string.format("state t=%d: %s -> %s (location %s)", game.tick, tostring(SN[e.old_state]), tostring(SN[pf.state]), tostring(pf.space_location and pf.space_location.name)))
  local lv = pf.last_visited_space_location
  if pf.state == defines.space_platform_state.on_the_path and lv and lv.name == "aquilo" and not st.left then st.left = game.tick end
  if lv and lv.name == "solar-system-edge" and not st.won then
    st.won = game.tick
    P(string.format("VICTORY CONDITION MET t=%d: last visited location is solar-system-edge (core/lualib/space-finish-script.lua). Flight from Aquilo %.1f min", game.tick, st.left and (game.tick - st.left) / 3600 or -1))
  end
end)

script.on_event(defines.events.on_tick, function(e)
  local ok, err = pcall(function()
    local t = e.tick
    if t == 2 then
      P("== t9 " .. tag .. " ship " .. SHIP)
      local f = game.forces.player
      set_research(f)
      game.map_settings.enemy_expansion.enabled = false
      game.map_settings.pollution.enabled = false
      local pf = f.create_space_platform{name = SHIP, planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      pf.apply_starter_pack(); st.pf = pf
    elseif t == 10 then
      local pf = st.pf; local s = pf.surface
      local inv = game.create_inventory(1); local stack = inv[1]
      P("import=" .. stack.import_stack(bps[BPKEY]) .. " blueprint " .. BPKEY)
      local hp = {x = 0, y = 0}
      for _, be in pairs(stack.get_blueprint_entities() or {}) do if be.name == "space-platform-hub" then hp = be.position end end
      local hubpos = pf.hub.position
      st.origin = {hubpos.x - hp.x, hubpos.y - hp.y}
      P(string.format("hub in blueprint at %.1f,%.1f, built with origin %.1f,%.1f", hp.x, hp.y, st.origin[1], st.origin[2]))
      stack.build_blueprint{surface = s, force = "player", position = st.origin, build_mode = defines.build_mode.forced}
      inv.destroy()
    elseif t > 10 and t < 120 then
      revive_all(st.pf.surface)
    elseif t == 120 then
      local pf = st.pf; local s = pf.surface
      P("modules " .. fulfil(s) .. " | ghosts left " .. #s.find_entities_filtered{type = "entity-ghost"} .. " | hubs " .. #s.find_entities_filtered{name = "space-platform-hub"} .. " | tiles " .. s.count_tiles_filtered{name = "space-platform-foundation"})
      for _, g in pairs(s.find_entities_filtered{type = "entity-ghost"}) do P("   ghost " .. g.ghost_name .. " @" .. g.position.x .. "," .. g.position.y) end
      local c = {}
      for _, x in pairs(s.find_entities_filtered{name = {"railgun-turret", "rocket-turret", "gun-turret", "thruster", "asteroid-collector", "fusion-reactor", "fusion-generator", "nuclear-reactor", "cargo-bay"}}) do count(c, x.name, 1) end
      P("built: " .. deaths_line(c))
      local items = HUB[SHIP]
      if BPKEY ~= SHIP then items = {["fusion-power-cell"] = 50} end
      if tag:find("rp") then items["repair-pack"] = (items["repair-pack"] or 0) + 200 end
      if tag:find("ammo") and SHIP == "victory" then
        -- ammo brought from Nauvis to the hub up to the ship's own targets (constant combinator of the blueprint)
        items["piercing-rounds-magazine"] = 3000; items["explosive-rocket"] = 2000; items["railgun-ammo"] = 1500
      end
      for k, v in pairs(items) do pf.hub.insert{name = k, count = v} end
      if SHIP == "corvette" then
        -- turret ammo as in the save (ship "aquilo"): 675 magazines in 48 gun turrets, 177 rockets in 12 rocket turrets
        for _, tu in pairs(s.find_entities_filtered{name = "gun-turret"}) do tu.insert{name = "firearm-magazine", count = 14} end
        for _, tu in pairs(s.find_entities_filtered{name = "rocket-turret"}) do tu.insert{name = "rocket", count = 15} end
      else
        -- a little ammo to start; the ship makes the rest from asteroids while it waits at Nauvis
        for _, tu in pairs(s.find_entities_filtered{name = "gun-turret"}) do tu.insert{name = "piercing-rounds-magazine", count = 10} end
        for _, tu in pairs(s.find_entities_filtered{name = "rocket-turret"}) do tu.insert{name = "explosive-rocket", count = 10} end
        for _, tu in pairs(s.find_entities_filtered{name = "railgun-turret"}) do tu.insert{name = "railgun-ammo", count = 5} end
      end
      if tag:find("solar") then
        -- start-up power the player can add by hand: 12 solar panels on new foundation on the left side of the ship,
        -- between two asteroid collectors and away from the thrusters
        local before = s.count_entities_filtered{force = "player"}
        local b = {l = 1e9}
        for _, tl in pairs(s.find_tiles_filtered{name = "space-platform-foundation", area = {{-200, 4}, {200, 12}}}) do
          if tl.position.x < b.l then b.l = tl.position.x end
        end
        local x0, y0 = b.l - 6, 4
        local tiles = {}
        for x = x0, b.l - 1 do for y = y0, y0 + 11 do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end end
        s.set_tiles(tiles, true, false)
        local n = 0
        for i = 0, 1 do for j = 0, 3 do
          local e2 = s.create_entity{name = "solar-panel", position = {x0 + 1.5 + 3 * i, y0 + 1.5 + 3 * j}, force = "player"}
          if e2 then n = n + 1 end
        end end
        P(string.format("solar: %d solar panels at x=%d..%d y=%d..%d | entities before %d after %d | thrusters %d", n, x0, b.l - 1, y0, y0 + 11, before, s.count_entities_filtered{force = "player"}, s.count_entities_filtered{name = "thruster"}))
      end
      local low = tonumber(tag:match("low(%d+)") or "0")
      if low > 0 and SHIP == "victory" then
        -- the player lowers the ammo targets in the ship's constant combinator: piercing, rockets and railgun ammo divided by N
        for _, cc in pairs(s.find_entities_filtered{name = "constant-combinator"}) do
          local cb = cc.get_control_behavior()
          for _, sec in pairs(cb.sections) do
            for i, fl in pairs(sec.filters) do
              if fl.value and (fl.value.name == "piercing-rounds-magazine" or fl.value.name == "explosive-rocket" or fl.value.name == "railgun-ammo") then
                local old = fl.min; fl.min = math.floor(fl.min / low); sec.set_slot(i, fl)
                P("low: " .. fl.value.name .. " target " .. old .. " -> " .. fl.min)
              end
            end
          end
        end
      end
      if tag:find("huge") then
        local n = 0
        for _, tu in pairs(s.find_entities_filtered{name = "rocket-turret"}) do tu.ignore_unprioritised_targets = false; n = n + 1 end
        P("huge: " .. n .. " rocket turrets now also shoot targets outside their priority list")
      end
      local green = {type = "circuit", compare_type = "and", condition = {first_signal = {type = "virtual", name = "signal-green"}, comparator = ">", constant = 0}}
      local aq, recs
      if SHIP == "corvette" then
        -- the user's ship waits for its ready signal and 60 s, as in its schedule in the save
        aq = {green, {type = "time", compare_type = "and", ticks = 3600}}
        recs = {{station = "nauvis", wait_conditions = {green, {type = "time", compare_type = "and", ticks = 3600}}}, {station = "aquilo", wait_conditions = aq}}
      else
        -- the Victory Ship schedule from the Nilaus blueprint: Nauvis, Gleba, Aquilo, edge
        aq = {{type = "all_requests_satisfied", compare_type = "and"}, green}
        recs = {{station = "nauvis", wait_conditions = {{type = "all_requests_satisfied", compare_type = "and"}, green, {type = "time", compare_type = "and", ticks = 1800}}},
          {station = "gleba", allows_unloading = false}, {station = "aquilo", wait_conditions = aq, allows_unloading = false}}
        if tag:find("gleba") then
          -- changed schedule: leave Nauvis without the ready signal, fill the ammo at Gleba
          recs[1].wait_conditions = {{type = "all_requests_satisfied", compare_type = "and"}, {type = "time", compare_type = "and", ticks = 1800}}
          recs[2].wait_conditions = {green}
        end
      end
      local extra = tonumber(tag:match("s(%d+)") or "0")
      if extra > 0 then aq[#aq + 1] = {type = "time", compare_type = "and", ticks = 3600 + extra * 600} end
      recs[#recs + 1] = {station = "solar-system-edge", wait_conditions = {{type = "time", compare_type = "and", ticks = 1800}}}
      pf.schedule = {current = 1, records = recs}
      pf.paused = false
      local names = {} for _, r in pairs(recs) do names[#names + 1] = r.station end
      P("schedule: " .. table.concat(names, " -> ") .. " | hub: " .. serpent.line(items))
    elseif t > 120 and t % 600 == 0 then
      local pf = st.pf
      if st.dead_hub or not pf.valid or not pf.hub or not pf.hub.valid then
        P("deaths: " .. deaths_line(st.deaths)); P("asteroids killed: " .. deaths_line(st.kills)); flush(); script.finish_test(true); return
      end
      local s = pf.surface
      st.dist = pf.distance or 0
      local barrel_cap = tag:find("plan10") and 10 or 1e9
      if SHIP == "victory" and tag:find("solar") and t < 120 + 36000 and (st.barrels or 0) < barrel_cap then
        -- the player puts fluoroketone barrels by hand into the barrel-emptying assembler (no inserter feeds it)
        for _, m in pairs(s.find_entities_filtered{name = "assembling-machine-3"}) do
          local r = m.get_recipe()
          if r and r.name == "empty-fluoroketone-cold-barrel" then
            local have = m.get_item_count("fluoroketone-cold-barrel")
            local want = 10 - have
            local avail = pf.hub.get_item_count("fluoroketone-cold-barrel")
            if want > 0 and avail > 0 then
              local n = m.insert{name = "fluoroketone-cold-barrel", count = math.min(want, avail)}
              if n > 0 then pf.hub.remove_item{name = "fluoroketone-cold-barrel", count = n}; st.barrels = (st.barrels or 0) + n end
            end
          end
        end
      end
      local ast = {}
      for _, a in pairs(s.find_entities_filtered{type = "asteroid"}) do count(ast, a.name:match("^(%a+)%-") or a.name, 1) end
      local dmg = 0
      for _, x in pairs(s.find_entities_filtered{force = "player"}) do if x.health and x.max_health and x.health < x.max_health then dmg = dmg + 1 end end
      if (st.left and not st.won) or t % 3600 == 0 then
        P(string.format("t=%6d min %5.1f | %-22s %-10s route %5.1f %% speed %4.0f km/s | hub hp %4.0f | damaged %3d | asteroids near %s | lost %s",
          t, t / 3600, tostring(SN[pf.state]), tostring(pf.space_location and pf.space_location.name or (pf.space_connection and pf.space_connection.name) or "-"),
          100 * st.dist, (pf.speed or 0) * 60, pf.hub.health, dmg, deaths_line(ast), deaths_line(st.deaths)))
        P("      ammo: " .. ammo_line(s, pf.hub) .. " | repair packs " .. pf.hub.get_item_count("repair-pack"))
        if SHIP == "victory" then
          -- the ship's own count: target minus what is on its ammo belts (decider input), and fusion cells left
          if not (st.dec and st.dec.valid) then
            for _, dc in pairs(s.find_entities_filtered{name = "decider-combinator"}) do
              local ps = dc.get_control_behavior().parameters
              local first = ps and ps.conditions and ps.conditions[1] and ps.conditions[1].first_signal
              if first and first.name == "thruster-fuel" then st.dec = dc end
            end
          end
          if st.dec and st.dec.valid then
            local n = st.dec.get_circuit_network(defines.wire_connector_id.combinator_input_red)
            local tt = {}
            if n then for _, sg in pairs(n.signals or {}) do if sg.signal.name == "piercing-rounds-magazine" or sg.signal.name == "explosive-rocket" or sg.signal.name == "railgun-ammo" then tt[#tt + 1] = sg.signal.name .. "=" .. sg.count end end end
            P("      short of target (target minus belts): " .. table.concat(tt, " ") .. " | fusion cells in hub " .. pf.hub.get_item_count("fusion-power-cell"))
          end
        end
        if pf.state == defines.space_platform_state.waiting_at_station or pf.state == defines.space_platform_state.waiting_for_departure then
          local ms = {}
          for _, m in pairs(s.find_entities_filtered{type = {"assembling-machine", "furnace"}}) do
            local r = m.get_recipe(); local k = (r and r.name or "none") .. ":"
            for kk, v in pairs(defines.entity_status) do if v == m.status then k = k .. kk end end
            count(ms, k, 1)
          end
          local chunks = s.count_entities_filtered{type = "asteroid-chunk"}
          local fl = {}
          for _, tk in pairs(s.find_entities_filtered{type = {"storage-tank", "thruster", "fusion-reactor", "fusion-generator", "reactor"}}) do
            local ok, fc = pcall(function() return tk.get_fluid_contents() end)
            if ok and fc then for k2, v in pairs(fc) do count(fl, tostring(k2), math.floor(type(v) == "number" and v or 0)) end end
          end
          local hubc = {}
          for _, it in pairs(pf.hub.get_inventory(defines.inventory.hub_main).get_contents()) do hubc[#hubc + 1] = it.name .. "=" .. it.count end
          local sig = pf.hub.get_signal({type = "virtual", name = "signal-green"}, defines.wire_connector_id.circuit_red, defines.wire_connector_id.circuit_green)
          P("      DIAG barrels by hand " .. (st.barrels or 0) .. " | green " .. tostring(sig) .. " | fluids " .. deaths_line(fl) .. " | hub " .. table.concat(hubc, " "))
          P("      DIAG machines " .. deaths_line(ms))
          local os2 = {}
          for _, m in pairs(s.find_entities_filtered{type = {"asteroid-collector", "fusion-reactor", "fusion-generator", "thruster", "solar-panel", "reactor", "generator", "inserter", "pump"}}) do
            local k = m.type .. ":"
            for kk, v in pairs(defines.entity_status) do if v == m.status then k = k .. kk end end
            count(os2, k, 1)
          end
          P("      DIAG other " .. deaths_line(os2))
          if tag:find("dbg") then
            for _, th in pairs(s.find_entities_filtered{name = "thruster"}) do
              local stn = "?" for kk, v in pairs(defines.entity_status) do if v == th.status then stn = kk end end
              local ok, fc = pcall(function() return th.get_fluid_contents() end)
              local ff = {} if ok and fc then for k2, v in pairs(fc) do ff[#ff + 1] = tostring(k2) .. "=" .. tostring(v) end end
              P(string.format("      DBG thruster @%.1f,%.1f status=%s fluids=%s", th.position.x, th.position.y, stn, table.concat(ff, " ")))
            end
            for _, dc in pairs(s.find_entities_filtered{name = "decider-combinator"}) do
              local cb = dc.get_control_behavior()
              local ps = cb and cb.parameters
              local first = ps and ps.conditions and ps.conditions[1] and ps.conditions[1].first_signal
              if first and first.name == "thruster-fuel" then
                for _, w in pairs({defines.wire_connector_id.combinator_input_red, defines.wire_connector_id.combinator_input_green, defines.wire_connector_id.combinator_output_red, defines.wire_connector_id.combinator_output_green}) do
                  local n = dc.get_circuit_network(w)
                  local tt = {}
                  if n then for _, sg in pairs(n.signals or {}) do if sg.signal.name:find("thruster") or sg.signal.name:find("ammo") or sg.signal.name:find("rocket") or sg.signal.name:find("magazine") or sg.signal.name:find("green") then tt[#tt + 1] = sg.signal.name .. "=" .. sg.count end end end
                  P("      DBG decider wire " .. w .. ": " .. table.concat(tt, " "))
                end
              end
            end
          end
        end
      end
      flush()
      if st.won and t > st.won + 3600 then
        P("deaths: " .. deaths_line(st.deaths)); P("asteroids killed: " .. deaths_line(st.kills)); flush(); script.finish_test(true)
      elseif t > 120 + 6 * 216000 then
        P("TIMEOUT after 6 h"); P("deaths: " .. deaths_line(st.deaths)); P("asteroids killed: " .. deaths_line(st.kills)); flush(); script.finish_test(true)
      end
    end
  end)
  if not ok then P("ERROR " .. tostring(err)); flush(); script.finish_test(false) end
end)
