local bps = require("bp")
local out = {}
local function P(s) out[#out + 1] = s end
local key = script.test_arg or "yumako"
local FRUIT = key == "yumako" and "yumako" or "jellynut"
local SEED = FRUIT .. "-seed"; local SOIL = "natural-" .. FRUIT .. "-soil"
local function flush() helpers.write_file("t6_" .. key .. ".txt", table.concat(out, "\n") .. "\n") end
local st = {}
script.on_event(defines.events.on_tick, function(e)
  local ok, err = pcall(function()
    local t = e.tick
    if t == 2 then
      game.forces.player.research_all_technologies()
      local s = game.planets["gleba"].create_surface(); st.s = s
      s.request_to_generate_chunks({0, 0}, 6); s.force_generate_chunk_requests()
      for _, x in pairs(s.find_entities({{-130, -130}, {130, 130}})) do if x.valid then x.destroy() end end
      local tiles = {}
      for x = -110, 110 do for y = -110, 110 do tiles[#tiles + 1] = {name = SOIL, position = {x, y}} end end
      s.set_tiles(tiles)
      s.create_global_electric_network(); s.create_entity{name = "electric-energy-interface", position = {105, 105}, force = "player"}
      local inv = game.create_inventory(1); local stack = inv[1]; P("== " .. key .. " import=" .. stack.import_stack(bps[key]))
      stack.build_blueprint{surface = s, force = "player", position = {0, 0}, build_mode = defines.build_mode.forced}
      for pass = 1, 3 do for _, g in pairs(s.find_entities_filtered{type = "entity-ghost"}) do if g.valid then g.revive() end end end
      st.towers = s.find_entities_filtered{name = "agricultural-tower"}
      P("towers " .. #st.towers .. " ghosts left " .. #s.find_entities_filtered{type = "entity-ghost"} .. " tile at 20,20: " .. s.get_tile(20, 20).name)
      for _, x in pairs(s.find_entities_filtered{force = "player"}) do x.destructible = false end
    elseif t > 2 then
      local s = st.s
      if t % 60 == 0 then
        for _, tw in pairs(st.towers) do
          if tw.get_item_count(SEED) < 20 then tw.insert{name = SEED, count = 40} end
          local o = tw.get_output_inventory(); if o then o.clear() end
        end
      end
      if t % 600 == 0 then for _, x in pairs(s.find_entities_filtered{force = "enemy"}) do x.destroy() end end
      if t % 18000 == 0 then
        local m = t / 3600
        local stats = game.forces.player.get_item_production_statistics(s)
        local plants = s.count_entities_filtered{type = "plant"}
        local made = stats.get_input_count(FRUIT)
        P(string.format("min %3d | %s harvested total %6d | last 5 min: %5d = %.0f/min | plants standing %d", m, FRUIT, made, made - (st.prev or 0), (made - (st.prev or 0)) / 5, plants))
        st.prev = made; flush()
        if m >= 60 then script.finish_test(true) end
      end
    end
  end)
  if not ok then P("ERROR " .. tostring(err)); flush(); script.finish_test(false) end
end)
