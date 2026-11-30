local bps = require("bp")
local out = {}
local function P(s) out[#out + 1] = s end
local key = script.test_arg or "exportadora_nauvis"
local function finish(ok) helpers.write_file("t3_" .. key .. ".txt", table.concat(out, "\n") .. "\n"); script.finish_test(ok) end
local st = {}
local function revive_all(s)
  local n = 0
  for _, g in pairs(s.find_entities_filtered{type = "tile-ghost"}) do if g.valid and g.revive() then n = n + 1 end end
  for _, g in pairs(s.find_entities_filtered{type = "entity-ghost"}) do if g.valid and g.revive() then n = n + 1 end end
  return n
end
script.on_event(defines.events.on_tick, function(e)
  local ok, err = pcall(function()
    if e.tick == 2 then
      P("== " .. key)
      local pf = game.forces.player.create_space_platform{name = "test", planet = "nauvis", starter_pack = "space-platform-starter-pack"}
      pf.apply_starter_pack(); st.pf = pf
    elseif e.tick == 10 then
      local s = st.pf.surface
      local inv = game.create_inventory(1); local stack = inv[1]
      P("import=" .. stack.import_stack(bps[key]))
      stack.build_blueprint{surface = s, force = "player", position = {0, 0}, build_mode = defines.build_mode.forced}
      st.bpn = stack.get_blueprint_entity_count()
    elseif e.tick > 10 and e.tick < 120 then
      revive_all(st.pf.surface)
    elseif e.tick == 120 then
      local pf = st.pf; local s = pf.surface; local hub = pf.hub
      local fail = {}
      for _, g in pairs(s.find_entities_filtered{type = "entity-ghost"}) do fail[#fail + 1] = g.ghost_name .. "@" .. g.position.x .. "," .. g.position.y end
      local cnt = {}
      for _, x in pairs(s.find_entities_filtered{force = "player"}) do if x.type ~= "entity-ghost" and x.type ~= "tile-ghost" then cnt[x.name] = (cnt[x.name] or 0) + 1 end end
      local tot = 0; for _, v in pairs(cnt) do tot = tot + v end
      P("blueprint entities=" .. st.bpn .. " built=" .. tot .. " | ghosts left " .. #fail .. " " .. table.concat(fail, " "):sub(1, 300) .. " | tile ghosts left " .. #s.find_entities_filtered{type = "tile-ghost"})
      P("thrusters=" .. (cnt["thruster"] or 0) .. " cargo-bays=" .. (cnt["cargo-bay"] or 0) .. " foundation tiles=" .. s.count_tiles_filtered{name = "space-platform-foundation"} .. " weight=" .. pf.weight)
      local inv = hub.get_inventory(defines.inventory.hub_main)
      P("hub slots=" .. #inv)
      local secs = hub.get_logistic_sections()
      for i, sec in pairs(secs.sections) do
        if sec.group ~= "" or i > 2 then
          P("  sec " .. i .. " group=[" .. tostring(sec.group) .. "] active=" .. tostring(sec.active) .. " n=" .. sec.filters_count)
          local k = 0
          for _, x in pairs(sec.filters) do if x.value and k < 3 then k = k + 1; P("      " .. serpent.line(x)) end end
        end
      end
      local sch = pf.get_schedule()
      P("records=" .. sch.get_record_count() .. " interrupts=" .. sch.interrupt_count)
      for _, it in pairs(sch.get_interrupts()) do P("  INT " .. serpent.line(it):sub(1, 1500)) end
      P("hub flags: " .. serpent.line{request_missing = pcall(function() return hub.request_missing_construction_materials end)})
      finish(true)
    end
  end)
  if not ok then P("ERROR " .. tostring(err)); finish(false) end
end)
