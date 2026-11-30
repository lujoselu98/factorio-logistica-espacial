local bps = require("bp")
local out = {}
local function P(s) out[#out + 1] = s end
local key = script.test_arg or "ss2"
local function flush() helpers.write_file("t5_" .. key .. ".txt", table.concat(out, "\n") .. "\n") end
local st = {}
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
script.on_event(defines.events.on_tick, function(e)
  local ok, err = pcall(function()
    local t = e.tick
    if t == 2 then
      game.forces.player.research_all_technologies()
      local pf = game.forces.player.create_space_platform{name = "test", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      pf.apply_starter_pack(); st.pf = pf
    elseif t == 10 then
      local inv = game.create_inventory(1); local stack = inv[1]; P("== " .. key .. " import=" .. stack.import_stack(bps[key]))
      stack.build_blueprint{surface = st.pf.surface, force = "player", position = {0, 0}, build_mode = defines.build_mode.forced}
    elseif t > 10 and t < 120 then
      local s = st.pf.surface
      for _, g in pairs(s.find_entities_filtered{type = "tile-ghost"}) do if g.valid then g.revive() end end
      for _, g in pairs(s.find_entities_filtered{type = "entity-ghost"}) do if g.valid then g.revive() end end
    elseif t == 120 then
      local s = st.pf.surface
      P("modules inserted: " .. fulfil(s) .. " | ghosts left " .. #s.find_entities_filtered{type = "entity-ghost"} .. " | collectors " .. #s.find_entities_filtered{name = "asteroid-collector"} .. " assemblers " .. #s.find_entities_filtered{type = "assembling-machine"})
      for _, x in pairs(s.find_entities_filtered{force = "player"}) do x.destructible = false end
    elseif t > 120 and (t - 120) % 36000 == 0 then
      local pf = st.pf; local hub = pf.hub
      local stats = game.forces.player.get_item_production_statistics(pf.surface)
      local m = (t - 120) / 3600
      P(string.format("min %3d | science made %6d (%.0f/min avg) | in hub: science %d iron %d | chunks in hub m/c/o %d/%d/%d | chunks collected total m/c/o %d/%d/%d", m, stats.get_input_count("space-science-pack"), stats.get_input_count("space-science-pack") / m, hub.get_item_count("space-science-pack"), hub.get_item_count("iron-plate"), hub.get_item_count("metallic-asteroid-chunk"), hub.get_item_count("carbonic-asteroid-chunk"), hub.get_item_count("oxide-asteroid-chunk"), stats.get_input_count("metallic-asteroid-chunk"), stats.get_input_count("carbonic-asteroid-chunk"), stats.get_input_count("oxide-asteroid-chunk")))
      flush()
      if m >= 120 then script.finish_test(true) end
    end
  end)
  if not ok then P("ERROR " .. tostring(err)); flush(); script.finish_test(false) end
end)
