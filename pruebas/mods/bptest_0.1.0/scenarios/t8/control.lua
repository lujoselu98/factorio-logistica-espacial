script.on_event(defines.events.on_tick, function(e)
  if e.tick ~= 2 then return end
  local out = {}
  local f = game.forces.player
  f.research_all_technologies()
  local names = {}
  for name, t in pairs(f.technologies) do if t.enabled and not t.researched and t.prototype.max_level > t.level then names[#names + 1] = name end end
  table.sort(names)
  for _, name in pairs(names) do
    local t = f.technologies[name]; local ing = {}
    for _, i in pairs(t.research_unit_ingredients) do ing[#ing + 1] = (i.name:gsub("%-science%-pack", "")) end
    out[#out + 1] = string.format("%-40s %3.0f s  %s", name, t.research_unit_energy / 60, table.concat(ing, " "))
  end
  helpers.write_file("t8.txt", table.concat(out, "\n") .. "\n"); script.finish_test(true)
end)
