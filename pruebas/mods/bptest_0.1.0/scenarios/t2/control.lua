local bps = require("bp")
local out = {}
local function P(s) out[#out + 1] = s end
local function sig(ent, conn, names)
  local t = {}
  local ok, s = pcall(function() return ent.get_signals(conn) end)
  if not ok or not s then return "(none)" end
  for _, x in pairs(s) do if names[x.signal.name] then t[#t + 1] = x.signal.name .. "=" .. x.count end end
  return #t > 0 and table.concat(t, " ") or "(0)"
end
local W = defines.wire_connector_id
local ITEM = (script.test_arg or ""):find("fulgora") and "big-mining-drill" or "recycler"; local SCI = "electromagnetic-science-pack"
local names = {[ITEM] = true, [SCI] = true, ["automation-science-pack"] = true, ["bioflux"] = true}
local st = {}
local function measure(tag)
  local pad, robo, ar = st.pad, st.robo, st.ar
  P("--- " .. tag .. " | pad holds " .. pad.get_item_count(ITEM) .. " | chest holds " .. st.chest.get_item_count(ITEM))
  P("  roboport red: " .. sig(robo, W.circuit_red, names) .. " | roboport green: " .. sig(robo, W.circuit_green, names))
  if ar then P("  arithmetic out green: " .. sig(ar, W.combinator_output_green, names)) end
  P("  pad green: " .. sig(pad, W.circuit_green, names) .. " | pad red: " .. sig(pad, W.circuit_red, names))
  if ar then
    local inv_status = {}; for k, v in pairs(defines.entity_status) do inv_status[v] = k end
    P("  arithmetic status=" .. tostring(inv_status[ar.status]) .. " energy=" .. ar.energy .. " in green: " .. sig(ar, W.combinator_input_green, names) .. " in red: " .. sig(ar, W.combinator_input_red, names))
    local cc = st.cc
    if cc then
      local cb = cc.get_control_behavior()
      P("  CC enabled=" .. tostring(cb.enabled) .. " sections=" .. cb.sections_count .. " green: " .. sig(cc, W.circuit_green, names) .. " status=" .. tostring(inv_status[cc.status]))
      for i, sec in pairs(cb.sections) do P("    section " .. i .. " group=[" .. tostring(sec.group) .. "] active=" .. tostring(sec.active) .. " filters=" .. sec.filters_count .. " first=" .. serpent.line(sec.filters[1])) end
    end
  end
  local pts = pad.get_logistic_point()
  for i, pt in pairs(pts) do
    local f = {}
    for _, x in pairs(pt.filters or {}) do if names[x.name] then f[#f + 1] = x.name .. "=" .. x.count end end
    P("  pad logistic point " .. i .. " mode=" .. pt.mode .. " filters: " .. (#f > 0 and table.concat(f, " ") or "(none of the test items)") .. " | total filters " .. #(pt.filters or {}))
  end
  for _, g in pairs(pad.surface.find_entities_filtered{type = "entity-ghost"}) do
    local near = {}
    for _, x in pairs(pad.surface.find_entities_filtered{area = {{g.position.x - 2.4, g.position.y - 2.4}, {g.position.x + 2.4, g.position.y + 2.4}}}) do if x ~= g then near[#near + 1] = x.name .. "@" .. x.position.x .. "," .. x.position.y end end
    if tag:sub(1, 1) == "A" then P("  ghost " .. g.ghost_name .. " at " .. g.position.x .. "," .. g.position.y .. " near: " .. table.concat(near, " ")) end
  end
  local net = pad.logistic_network
  P("  logistic network of pad: " .. (net and ("yes, contents " .. ITEM .. "=" .. net.get_item_count(ITEM)) or "NONE"))
end
script.on_event(defines.events.on_tick, function(e)
  local ok, err = pcall(function()
    if e.tick == 2 then
      local key = script.test_arg or "ours_fulgora"; P("== " .. key)
      local s = game.surfaces[1]
      s.request_to_generate_chunks({0, 0}, 8); s.force_generate_chunk_requests()
      for _, pl in pairs(game.players) do if pl.character then pl.teleport({140, 140}) end end
      for _, x in pairs(s.find_entities({{-150, -150}, {150, 150}})) do if x.valid and x.type ~= "character" then x.destroy() end end
      local tiles = {}
      for x = -120, 120 do for y = -120, 120 do tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}} end end
      s.set_tiles(tiles)
      s.create_global_electric_network()
      local eei = s.create_entity{name = "electric-energy-interface", position = {100, 100}, force = "player"}
      P("energy interface " .. tostring(eei and eei.valid))
      local inv = game.create_inventory(1); local stack = inv[1]
      P("import=" .. stack.import_stack(bps[key]))
      local ghosts = stack.build_blueprint{surface = s, force = "player", position = {0, 0}, build_mode = defines.build_mode.forced}
      local n, fail = 0, 0
      for _, g in pairs(ghosts) do if g.valid then local r = g.revive(); if r then n = n + 1 else fail = fail + 1 end end end
      for _, g in pairs(s.find_entities_filtered{type = "entity-ghost"}) do if g.revive() then n = n + 1 else fail = fail + 1 end end
      P("ghosts placed=" .. #ghosts .. " revived=" .. n .. " failed=" .. fail .. " blueprint entities=" .. stack.get_blueprint_entity_count())
      st.pad = s.find_entities_filtered{name = "cargo-landing-pad"}[1]
      st.robo = s.find_entities_filtered{name = "roboport"}[1]
      st.ar = s.find_entities_filtered{name = "arithmetic-combinator"}[1]
      for _, c in pairs(s.find_entities_filtered{name = "constant-combinator"}) do if c.get_control_behavior().sections_count > 1 then st.cc = c end end
      P("pad " .. tostring(st.pad and st.pad.valid) .. " roboports " .. #s.find_entities_filtered{name = "roboport"} .. " arithmetic " .. #s.find_entities_filtered{name = "arithmetic-combinator"})
      local pos = s.find_non_colliding_position("passive-provider-chest", st.robo.position, 20, 1)
      st.chest = s.create_entity{name = "passive-provider-chest", position = pos, force = "player"}
      P("chest at " .. serpent.line(pos) .. " robo at " .. serpent.line(st.robo.position) .. " pad at " .. serpent.line(st.pad.position))
      local cb = st.pad.get_control_behavior()
      for _, g in pairs(s.find_entities_filtered{type = "entity-ghost"}) do P("  unrevived ghost: " .. g.ghost_name .. " at " .. serpent.line(g.position)) end
    elseif e.tick == 100 then
      for _, g in pairs(st.pad.surface.find_entities_filtered{type = "entity-ghost"}) do P("  late revive " .. g.ghost_name .. ": " .. tostring(g.revive() ~= nil)) end
    elseif e.tick == 200 then measure("A: empty")
      st.pad.insert{name = ITEM, count = 8}
    elseif e.tick == 400 then measure("B: 8 in pad")
      st.chest.insert{name = ITEM, count = 5}
    elseif e.tick == 600 then measure("C: 8 in pad + 5 in chest")
      st.pad.insert{name = ITEM, count = 12}; st.pad.insert{name = SCI, count = 300}; st.chest.insert{name = SCI, count = 500}
    elseif e.tick == 800 then measure("D: 20 in pad + 5 in chest, 300 EM science in pad")
      helpers.write_file("t2_" .. (script.test_arg or "x") .. ".txt", table.concat(out, "\n") .. "\n"); script.finish_test(true)
    end
  end)
  if not ok then P("ERROR " .. tostring(err)); helpers.write_file("t2_" .. (script.test_arg or "x") .. ".txt", table.concat(out, "\n") .. "\n"); script.finish_test(false) end
end)
