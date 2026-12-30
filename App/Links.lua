local _, ns = ...

local Links = {}
ns.Links = Links

local PATHS = {
	["background.texture"] = { kind = "background", section = "background", field = "texture" },
	["background.color"] = { kind = "color", section = "background", field = "color" },
	["border.texture"] = { kind = "border", section = "border", field = "texture" },
	["border.color"] = { kind = "color", section = "border", field = "color" },
	widthFormula = { kind = "formula", field = "widthFormula" },
	heightFormula = { kind = "formula", field = "heightFormula" },
}

local function FindContainer(definition, path)
	if not path.section then
		return definition
	end

	local section = definition[path.section]
	return type(section) == "table" and section or nil
end

local function Read(definition, path)
	local container = FindContainer(definition, path)
	return container and container[path.field]
end

local function SetLinks(record, links)
	record.links = next(links) and links or nil
end

function Links.GetKey(section, field)
	return section and (section .. "." .. field) or field
end

function Links.Strip(record)
	local definition = CopyTable(record)
	definition.links = nil

	return definition
end

function Links.Find(record, theme, key)
	local path = PATHS[key]
	if not record then
		return nil
	end
	if Read(record, path) ~= nil then
		return record.links and record.links[key]
	end
	if path.section and record[path.section] == false then
		return nil
	end

	return theme and Links.Find(theme, nil, key)
end

function Links.CollectSection(section, getLink)
	local links = {}
	for key, path in pairs(PATHS) do
		if path.section == section then
			links[key] = getLink(key)
		end
	end

	return links
end

function Links.Update(record, previous, changes, newLinks)
	local links = CopyTable(previous or {})
	for key, path in pairs(PATHS) do
		if path.section and changes[path.section] == false then
			links[key] = nil
		elseif Read(changes, path) ~= nil then
			links[key] = newLinks and newLinks[key]
		end
	end
	SetLinks(record, links)
end

function Links.SetSection(record, section, newLinks)
	local links = record.links or {}
	for key, path in pairs(PATHS) do
		if path.section == section then
			links[key] = Read(record, path) ~= nil and newLinks and newLinks[key] or nil
		end
	end
	SetLinks(record, links)
end

function Links.Replace(record, kind, id, value)
	for key, linked in pairs(record.links or {}) do
		local path = PATHS[key]
		local container = path and FindContainer(record, path)
		if container and path.kind == kind and linked == id then
			container[path.field] = type(value) == "table" and CopyTable(value) or value
		end
	end
end

function Links.Remove(record, kind, id)
	local links = {}
	for key, linked in pairs(record.links or {}) do
		if linked ~= id or PATHS[key].kind ~= kind then
			links[key] = linked
		end
	end
	SetLinks(record, links)
end

function Links.Refresh(section, value, links, getValue)
	if type(value) ~= "table" then
		return value, links
	end

	local definition, current = { [section] = CopyTable(value) }, {}
	for key, id in pairs(links or {}) do
		local path = PATHS[key]
		local saved = getValue(path.kind, id)
		if saved ~= nil and Read(definition, path) ~= nil then
			definition[section][path.field] = type(saved) == "table" and CopyTable(saved) or saved
			current[key] = id
		end
	end

	return definition[section], current
end

function Links.Match(record, findId)
	local links = {}
	for key, path in pairs(PATHS) do
		local value = Read(record, path)
		if value ~= nil then
			links[key] = findId(path.kind, value)
		end
	end
	SetLinks(record, links)
end

function Links.Visit(record, visit)
	for key, id in pairs(record.links or {}) do
		if PATHS[key] then
			visit(PATHS[key].kind, id, key)
		end
	end
end

function Links.Remap(record, findId)
	local links = {}
	if type(record.links) == "table" then
		for key, id in pairs(record.links) do
			local path = PATHS[key]
			if path and type(id) == "string" and Read(record, path) ~= nil then
				links[key] = findId(path.kind, id)
			end
		end
	end
	SetLinks(record, links)
end
