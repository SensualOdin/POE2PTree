-- Path of Building
--
-- Module: Gemini API
-- Integration with Google Gemini AI for build generation
--

local curl = require("lcurl.safe")
local dkjson = require("dkjson")

local GeminiAPI = {}

GeminiAPI.apiKey = nil
GeminiAPI.model = "gemini-2.0-flash"
GeminiAPI.endpoint = "https://generativelanguage.googleapis.com/v1beta/models/"
GeminiAPI.buildGuide = nil

-- Initialize with API key from settings
function GeminiAPI:Init()
	self.apiKey = main.geminiApiKey or ""
	
	-- Load the AI Build Guide knowledge document
	local guideModule = LoadModule("Data/AIBuildGuide")
	if guideModule and guideModule.content then
		self.buildGuide = guideModule.content
		ConPrintf("AI Build Guide loaded successfully")
	else
		ConPrintf("Warning: AI Build Guide not found")
		self.buildGuide = ""
	end
end

-- Set API key
function GeminiAPI:SetApiKey(key)
	self.apiKey = key
	main.geminiApiKey = key
end

-- Check if API key is configured
function GeminiAPI:IsConfigured()
	return self.apiKey and self.apiKey ~= ""
end

-- Make API request to Gemini
function GeminiAPI:MakeRequest(prompt, callback)
	if not self:IsConfigured() then
		callback(false, "Gemini API key not configured. Please add your API key in Settings.")
		return
	end

	local url = self.endpoint .. self.model .. ":generateContent?key=" .. self.apiKey
	
	local requestBody = {
		contents = {
			{
				parts = {
					{
						text = prompt
					}
				}
			}
		},
		generationConfig = {
			temperature = 0.7,
			maxOutputTokens = 8192,
		}
	}

	local jsonBody = dkjson.encode(requestBody)
	local responseData = ""

	ConPrintf("Sending request to Gemini API...")

	local easy = curl.easy()
	easy:setopt_url(url)
	easy:setopt(curl.OPT_POST, 1)
	easy:setopt(curl.OPT_POSTFIELDS, jsonBody)
	easy:setopt(curl.OPT_HTTPHEADER, {
		"Content-Type: application/json"
	})
	easy:setopt_writefunction(function(data)
		responseData = responseData .. data
		return true
	end)

	local ok, err = easy:perform()
	local responseCode = easy:getinfo(curl.INFO_RESPONSE_CODE)
	easy:close()

	if not ok then
		ConPrintf("Gemini API request failed: %s", err)
		callback(false, "Network error: " .. tostring(err))
		return
	end

	if responseCode ~= 200 then
		ConPrintf("Gemini API returned error code: %d", responseCode)
		ConPrintf("Response: %s", responseData)
		callback(false, "API error (code " .. responseCode .. "): " .. responseData)
		return
	end

	-- Parse response
	local response, pos, err = dkjson.decode(responseData)
	if not response then
		ConPrintf("Failed to parse Gemini response: %s", err)
		callback(false, "Failed to parse API response")
		return
	end

	-- Extract generated text
	if response.candidates and response.candidates[1] and 
	   response.candidates[1].content and response.candidates[1].content.parts and
	   response.candidates[1].content.parts[1] then
		local generatedText = response.candidates[1].content.parts[1].text
		ConPrintf("Received response from Gemini API")
		callback(true, generatedText)
	else
		ConPrintf("Unexpected response format from Gemini API")
		callback(false, "Unexpected response format from API")
	end
end

-- Generate a build based on user requirements
function GeminiAPI:GenerateBuild(buildRequest, callback)
	local prompt = self:CreateBuildPrompt(buildRequest)
	
	self:MakeRequest(prompt, function(success, response)
		if not success then
			callback(false, response)
			return
		end
		
		-- Parse the build response
		local buildData = self:ParseBuildResponse(response)
		if buildData then
			callback(true, buildData)
		else
			callback(false, "Failed to parse build data from AI response")
		end
	end)
end

-- Create a detailed prompt for build generation
function GeminiAPI:CreateBuildPrompt(buildRequest)
	-- PoE2 classes and their ascendancies
	local poe2Classes = {
		{name = "Warrior", ascendancies = {"Titan", "Warbringer", "Smith of Kitava"}},
		{name = "Ranger", ascendancies = {"Deadeye", "Pathfinder"}},
		{name = "Witch", ascendancies = {"Infernalist", "Blood Mage", "Lich"}},
		{name = "Mercenary", ascendancies = {"Tactician", "Witchhunter", "Gemling Legionnaire"}},
		{name = "Monk", ascendancies = {"Invoker", "Acolyte of Chayula"}},
		{name = "Sorceress", ascendancies = {"Stormweaver", "Chronomancer"}},
		{name = "Huntress", ascendancies = {"Amazon", "Ritualist"}},
	}
	
	local classInfo = {}
	for _, class in ipairs(poe2Classes) do
		table.insert(classInfo, class.name .. " (Ascendancies: " .. table.concat(class.ascendancies, ", ") .. ")")
	end
	
	-- Get actual notables and keystones from the tree
	local keystones = self:GetAvailableKeystones()
	local notables = self:GetAvailableNotables()
	local ascendancyNotables = self:GetAscendancyNotables()
	
	-- Build ascendancy notables list
	local ascendancyInfo = {}
	for ascName, nodes in pairs(ascendancyNotables) do
		table.insert(ascendancyInfo, ascName .. ": " .. table.concat(nodes, ", "))
	end
	table.sort(ascendancyInfo)
	
	local keystoneList = table.concat(keystones, ", ")
	local notableList = table.concat(notables, ", ")
	local ascendancyNotableList = table.concat(ascendancyInfo, "\n")
	
	-- Include the build guide as foundational knowledge
	local buildGuideSection = ""
	if self.buildGuide and self.buildGuide ~= "" then
		buildGuideSection = [[

=== BUILD CREATION KNOWLEDGE (Study this carefully!) ===
]] .. self.buildGuide .. [[

=== END OF BUILD GUIDE ===

]]
	end

	local prompt = [[You are an expert PATH OF EXILE 2 build planner. This is POE2, NOT Path of Exile 1!
]] .. buildGuideSection .. [[
CRITICAL: POE2 has a COMPLETELY DIFFERENT passive tree than POE1. Node names from POE1 DO NOT EXIST.

=== POE2 CLASSES (each starts in a different area of the tree) ===
]] .. table.concat(classInfo, "\n") .. [[

=== AVAILABLE KEYSTONES (use ONLY these exact names) ===
]] .. keystoneList .. [[

=== AVAILABLE NOTABLES (use ONLY these exact names) ===
]] .. notableList .. [[

=== ASCENDANCY NOTABLES BY CLASS ===
]] .. ascendancyNotableList .. [[

=== USER'S BUILD REQUEST ===
]] .. buildRequest .. [[

=== BUILD PLANNING STRATEGY ===
Think step by step:
1. What CLASS starts closest to nodes that benefit this build type?
2. What NOTABLES directly boost this build's main damage/defense?
3. What's the most EFFICIENT PATH through the tree? (don't zigzag across the tree!)

NODE SELECTION GUIDELINES:
- For MINION builds: Look for notables with "Minion", "Summoned", "Zombie", "Skeleton", "Spirit", "Companion" in the name
- For SPELL builds: Look for "Spell", "Cast", "Mana", elemental damage types
- For ATTACK builds: Look for "Attack", weapon types, "Melee", "Projectile"
- For DEFENSE: Look for "Life", "Energy Shield", "Armour", "Evasion", "Resistance"

PATHING RULES:
- Start with notables NEAR your class starting area
- Build outward in 1-2 directions, don't scatter across the whole tree
- Group related notables together (all minion nodes in one area, etc.)
- Early levels (1-40): Focus on nearby survival + core damage nodes
- Mid levels (40-70): Expand to more specialized damage nodes
- Late levels (70-90): Pick up powerful keystones and distant notables

=== RESPONSE FORMAT (JSON only) ===
{
  "buildName": "Descriptive Build Name",
  "class": "Warrior/Ranger/Witch/Mercenary/Monk/Sorceress/Huntress",
  "ascendancy": "Valid ascendancy for chosen class",
  "level": 90,
  "mainSkills": ["Primary Skill", "Secondary Skill"],
  "supportGems": {
    "Primary Skill": ["Support 1", "Support 2", "Support 3"]
  },
  "keystonePassives": ["List 1-3 keystones that synergize with the build"],
  "notablePassives": [
    "List 20-35 notables in LEVELING ORDER",
    "First notables should be CLOSE to class start",
    "Group related notables together",
    "EVERY notable must be from the AVAILABLE NOTABLES list above"
  ],
  "ascendancyPassives": ["3-5 ascendancy notables from YOUR chosen ascendancy only"],
  "attributes": {"strength": 100, "dexterity": 100, "intelligence": 100},
  "defenseStrategy": "How this build stays alive",
  "offenseStrategy": "How this build deals damage",
  "gearPriorities": ["Key stat 1", "Key stat 2", "Key stat 3"],
  "explanation": "Build concept and playstyle summary"
}

=== CRITICAL RULES ===
1. ONLY use node names that appear EXACTLY in the lists above - copy the names exactly!
2. POE1 nodes DO NOT EXIST: "Spiritual Aid", "Spiritual Command", "Minion Instability", "Necromantic Aegis" are INVALID
3. For minion builds, search the notable list for: Necromantic, Awakened, Undead, Minion, Spirit, etc.
4. List notables in the order a player should take them while leveling (nearby nodes first!)
5. Don't pick random scattered nodes - build an efficient connected path through the tree

=== PATHING RESTRICTION (VERY IMPORTANT!) ===
- WITCH/SORCERESS builds must stay in the TOP HALF of the tree. Use Energy Shield, NOT Life!
- RANGER/MERCENARY builds must stay in the RIGHT HALF. Use Evasion!
- WARRIOR builds stay in the BOTTOM. Use Life + Armour!
- MONK/HUNTRESS builds stay in the LEFT HALF.
- NEVER path across the entire tree! A Witch going to the Warrior area is WRONG!
- Pick NEARBY defense nodes, not the "best" defense nodes far away!

Generate the Path of Exile 2 build now (JSON only):]]

	return prompt
end

-- Parse the AI response into structured build data
function GeminiAPI:ParseBuildResponse(response)
	-- Try to extract JSON from the response
	local jsonStart = response:find("{")
	local jsonEnd = response:find("}[^}]*$")
	
	if not jsonStart or not jsonEnd then
		ConPrintf("Could not find JSON in response")
		return nil
	end
	
	local jsonStr = response:sub(jsonStart, jsonEnd)
	local buildData, pos, err = dkjson.decode(jsonStr)
	
	if not buildData then
		ConPrintf("Failed to parse build JSON: %s", err)
		return nil
	end
	
	return buildData
end

-- Apply generated build to the current build
function GeminiAPI:ApplyBuildData(build, buildData, autoAllocateNodes)
	if not build or not buildData then
		return false, nil
	end

	local allocationReport = {
		allocated = {},
		notFound = {},
		failed = {},
		pointsUsed = 0
	}
	
	-- Store the AI leveling order for display on the tree
	build.aiLevelingOrder = {}
	build.aiLevelingNodeIds = {}

	-- Set build name
	if buildData.buildName then
		build.buildName = buildData.buildName
	end

	-- Set character level (disable auto mode so it doesn't recalculate)
	if buildData.level then
		build.characterLevel = math.min(math.max(buildData.level, 1), 100)
		build.characterLevelAutoMode = false
		if build.controls.levelScalingButton then
			build.controls.levelScalingButton.label = "Manual"
		end
		if build.controls.characterLevel then
			build.controls.characterLevel:SetText(build.characterLevel)
		end
	end

	-- Set class and ascendancy
	if buildData.class then
		local tree = build.spec.tree
		local classId = tree.classNameMap[buildData.class]
		if classId then
			build.spec:SelectClass(classId)
			
			-- Set ascendancy if provided
			if buildData.ascendancy and buildData.ascendancy ~= "None" then
				local ascendInfo = tree.ascendNameMap[buildData.ascendancy]
				if ascendInfo then
					build.spec:SelectAscendClass(ascendInfo.ascendClassId)
				end
			end
		end
	end

	-- Auto-allocate passive nodes if requested
	if autoAllocateNodes then
		allocationReport = self:AutoAllocatePassives(build, buildData)
	end

	build.modFlag = true
	build.buildFlag = true
	
	return true, allocationReport
end

-- Find node by name in the tree
function GeminiAPI:FindNodeByName(tree, nodeName)
	local nameLower = nodeName:lower()
	
	-- First pass: exact match
	for nodeId, node in pairs(tree.nodes) do
		if node.name and node.name:lower() == nameLower then
			return nodeId, node
		end
	end
	
	-- Second pass: partial match (for cases with extra text)
	for nodeId, node in pairs(tree.nodes) do
		if node.name and node.name:lower():find(nameLower, 1, true) then
			return nodeId, node
		end
	end
	
	-- Third pass: fuzzy match (for typos)
	for nodeId, node in pairs(tree.nodes) do
		if node.name then
			local nodeNameLower = node.name:lower()
			-- Check if most words match
			local matchCount = 0
			local totalWords = 0
			for word in nameLower:gmatch("%w+") do
				totalWords = totalWords + 1
				if nodeNameLower:find(word, 1, true) then
					matchCount = matchCount + 1
				end
			end
			if totalWords > 0 and matchCount / totalWords >= 0.6 then
				return nodeId, node
			end
		end
	end
	
	return nil, nil
end

-- Auto-allocate passive tree nodes based on AI recommendations
function GeminiAPI:AutoAllocatePassives(build, buildData)
	local report = {
		allocated = {},
		notFound = {},
		failed = {},
		pointsUsed = 0,
		ascendancyAllocated = {},
		ascendancyFailed = {}
	}
	
	local spec = build.spec
	local tree = spec.tree
	
	-- Combine keystones and notables - notables first (they define the build path), then keystones
	local nodesToAllocate = {}
	
	-- Add notables first (in order provided by AI - should be in logical path order)
	if buildData.notablePassives then
		for _, notable in ipairs(buildData.notablePassives) do
			table.insert(nodesToAllocate, {name = notable, type = "notable"})
		end
	end
	
	-- Add keystones after (they're usually more spread out)
	if buildData.keystonePassives then
		for _, keystone in ipairs(buildData.keystonePassives) do
			table.insert(nodesToAllocate, {name = keystone, type = "keystone"})
		end
	end
	
	-- Ascendancy nodes will be handled separately after main tree
	local ascendancyNodesToAllocate = {}
	if buildData.ascendancyPassives then
		for _, ascNode in ipairs(buildData.ascendancyPassives) do
			table.insert(ascendancyNodesToAllocate, {name = ascNode, type = "ascendancy"})
		end
	end
	
	-- Track nodes we couldn't allocate to retry later
	local retryList = {}
	local maxRetries = 3
	
	for retry = 1, maxRetries do
		-- Rebuild paths at the start of each retry cycle
		spec:BuildAllDependsAndPaths()
		
		local nodesToProcess = retry == 1 and nodesToAllocate or retryList
		retryList = {}
		
		for _, nodeInfo in ipairs(nodesToProcess) do
			-- Check point limit first
			local used = spec:CountAllocNodes()
			local limit = build.characterLevel
			if used >= limit then
				ConPrintf("Reached point limit (%d/%d), stopping allocation", used, limit)
				break
			end
			
			local nodeId, treeNode = self:FindNodeByName(tree, nodeInfo.name)
			
			if not nodeId then
				if retry == 1 then
					table.insert(report.notFound, nodeInfo.name)
					ConPrintf("Could not find node: %s", nodeInfo.name)
				end
			else
				-- Get the spec's version of this node
				local specNode = spec.nodes[nodeId]
				
				if not specNode then
					if retry == maxRetries then
						table.insert(report.failed, nodeInfo.name)
					end
					ConPrintf("Node not in spec: %s (ID: %d)", nodeInfo.name, nodeId)
				elseif specNode.alloc then
					-- Already allocated, skip
					ConPrintf("Node already allocated: %s", nodeInfo.name)
				elseif specNode.path and #specNode.path > 0 then
					-- Node has a path, we can allocate it
					spec:AllocNode(specNode)
					table.insert(report.allocated, nodeInfo.name)
					report.pointsUsed = spec:CountAllocNodes()
					ConPrintf("Allocated node: %s (ID: %d, points: %d)", nodeInfo.name, nodeId, report.pointsUsed)
					
					-- Track this node for the leveling order display
					local orderNum = #build.aiLevelingOrder + 1
					table.insert(build.aiLevelingOrder, {name = nodeInfo.name, nodeId = nodeId, order = orderNum})
					build.aiLevelingNodeIds[nodeId] = orderNum
					
					-- Rebuild paths after each allocation so more nodes become reachable
					spec:BuildAllDependsAndPaths()
				else
					-- No path available yet - add to retry list
					table.insert(retryList, nodeInfo)
					if retry == maxRetries then
						table.insert(report.failed, nodeInfo.name)
						ConPrintf("No path to node after %d retries: %s (ID: %d)", maxRetries, nodeInfo.name, nodeId)
					else
						ConPrintf("No path yet to node: %s, will retry", nodeInfo.name)
					end
				end
			end
		end
		
		-- If nothing left to retry, we're done
		if #retryList == 0 then
			break
		end
	end
	
	-- Now allocate ascendancy nodes (max 8 points in PoE2)
	local maxAscendancyPoints = 8
	if #ascendancyNodesToAllocate > 0 then
		spec:BuildAllDependsAndPaths()
		
		-- Count current ascendancy points
		local function countAscendancyPoints()
			local count = 0
			for nodeId, node in pairs(spec.allocNodes) do
				if node.ascendancyName and node.type ~= "AscendClassStart" then
					count = count + 1
				end
			end
			return count
		end
		
		for _, nodeInfo in ipairs(ascendancyNodesToAllocate) do
			-- Check if we've hit the ascendancy point limit
			local currentAscPoints = countAscendancyPoints()
			if currentAscPoints >= maxAscendancyPoints then
				ConPrintf("Reached ascendancy point limit (%d/%d), stopping", currentAscPoints, maxAscendancyPoints)
				break
			end
			
			local nodeId, treeNode = self:FindNodeByName(tree, nodeInfo.name)
			
			if not nodeId then
				table.insert(report.ascendancyFailed, nodeInfo.name)
				ConPrintf("Could not find ascendancy node: %s", nodeInfo.name)
			else
				local specNode = spec.nodes[nodeId]
				
				if not specNode then
					table.insert(report.ascendancyFailed, nodeInfo.name)
					ConPrintf("Ascendancy node not in spec: %s (ID: %d)", nodeInfo.name, nodeId)
				elseif specNode.alloc then
					ConPrintf("Ascendancy node already allocated: %s", nodeInfo.name)
				elseif specNode.path and #specNode.path > 0 then
					-- Check how many points this allocation would cost
					local pathCost = #specNode.path
					if currentAscPoints + pathCost > maxAscendancyPoints then
						ConPrintf("Skipping ascendancy node %s - would exceed point limit (need %d, have %d/%d)", 
							nodeInfo.name, pathCost, currentAscPoints, maxAscendancyPoints)
						table.insert(report.ascendancyFailed, nodeInfo.name .. " (exceeds limit)")
					else
						spec:AllocNode(specNode)
						table.insert(report.ascendancyAllocated, nodeInfo.name)
						ConPrintf("Allocated ascendancy node: %s (ID: %d, cost: %d points)", nodeInfo.name, nodeId, pathCost)
						spec:BuildAllDependsAndPaths()
					end
				else
					table.insert(report.ascendancyFailed, nodeInfo.name)
					ConPrintf("No path to ascendancy node: %s (ID: %d)", nodeInfo.name, nodeId)
				end
			end
		end
		
		report.ascendancyPointsUsed = countAscendancyPoints()
	end
	
	-- Final rebuild and save undo state
	if #report.allocated > 0 or #report.ascendancyAllocated > 0 then
		spec:BuildAllDependsAndPaths()
		spec:AddUndoState()
	end
	
	return report
end

-- Find a path to a node using breadth-first search
function GeminiAPI:FindPathToNode(spec, targetNodeId)
	local targetNode = spec.nodes[targetNodeId]
	if not targetNode then
		return nil
	end
	
	-- BFS to find shortest path from any allocated node
	local queue = {}
	local visited = {}
	local parent = {}
	
	-- Start from all allocated nodes
	for nodeId, node in pairs(spec.allocNodes) do
		table.insert(queue, nodeId)
		visited[nodeId] = true
	end
	
	-- Also start from class start node if nothing allocated
	if #queue == 0 then
		for nodeId, node in pairs(spec.nodes) do
			if node.type == "ClassStart" then
				table.insert(queue, nodeId)
				visited[nodeId] = true
				break
			end
		end
	end
	
	-- BFS
	while #queue > 0 do
		local currentId = table.remove(queue, 1)
		
		if currentId == targetNodeId then
			-- Found it! Build path
			local path = {}
			local id = currentId
			while parent[id] do
				table.insert(path, 1, id)
				id = parent[id]
			end
			return path
		end
		
		-- Check connected nodes
		local currentNode = spec.nodes[currentId]
		if currentNode then
			for _, linkedNode in ipairs(currentNode.linked) do
				if linkedNode and not visited[linkedNode.id] then
					visited[linkedNode.id] = true
					parent[linkedNode.id] = currentId
					table.insert(queue, linkedNode.id)
				end
			end
		end
	end
	
	return nil -- No path found
end

-- Get available skills for prompting
function GeminiAPI:GetAvailableSkills()
	local skills = {}
	if data and data.gems then
		for name, gemData in pairs(data.gems) do
			if gemData.grantedEffect and not gemData.grantedEffect.support then
				table.insert(skills, name)
			end
		end
	end
	return skills
end

-- Get available keystones for prompting
function GeminiAPI:GetAvailableKeystones()
	local keystones = {}
	local treeData = main.tree and main.tree[latestTreeVersion]
	if treeData and treeData.nodes then
		for nodeId, node in pairs(treeData.nodes) do
			if node.isKeystone and node.name then
				keystones[node.name] = true
			end
		end
	end
	local result = {}
	for name, _ in pairs(keystones) do
		table.insert(result, name)
	end
	return result
end

-- Get available notables for prompting
function GeminiAPI:GetAvailableNotables()
	local notables = {}
	local treeData = main.tree and main.tree[latestTreeVersion]
	if treeData and treeData.nodes then
		for nodeId, node in pairs(treeData.nodes) do
			if node.isNotable and node.name and not node.ascendancyName then
				notables[node.name] = true
			end
		end
	end
	local result = {}
	for name, _ in pairs(notables) do
		table.insert(result, name)
	end
	table.sort(result)
	return result
end

-- Get available ascendancy notables for prompting, organized by ascendancy
function GeminiAPI:GetAscendancyNotables()
	local ascendancies = {}
	local treeData = main.tree and main.tree[latestTreeVersion]
	if treeData and treeData.nodes then
		for nodeId, node in pairs(treeData.nodes) do
			if node.isNotable and node.name and node.ascendancyName then
				if not ascendancies[node.ascendancyName] then
					ascendancies[node.ascendancyName] = {}
				end
				table.insert(ascendancies[node.ascendancyName], node.name)
			end
		end
	end
	return ascendancies
end

return GeminiAPI
