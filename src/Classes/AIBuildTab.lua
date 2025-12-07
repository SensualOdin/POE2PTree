-- Path of Building
--
-- Class: AI Build Tab
-- AI-powered build generation tab using Google Gemini
--
local ipairs = ipairs
local t_insert = table.insert

local AIBuildTabClass = newClass("AIBuildTab", "UndoHandler", "ControlHost", "Control", function(self, build)
	self.UndoHandler()
	self.ControlHost()
	self.Control()

	self.build = build

	-- Load Gemini API module
	self.geminiAPI = LoadModule("Modules/GeminiAPI")
	self.geminiAPI:Init()

	self.buildRequest = ""
	self.generatedBuildData = nil
	self.isGenerating = false
	self.errorMessage = nil

	-- Title
	self.controls.title = new("LabelControl", {"TOPLEFT", self, "TOPLEFT"}, {20, 20, 0, 28}, "^7AI Build Generator")
	self.controls.title.label = function()
		return "^xFFD700AI Build Generator powered by Google Gemini"
	end
	t_insert(self.controls, self.controls.title)

	-- API Key status
	self.controls.apiStatus = new("LabelControl", {"TOPLEFT", self.controls.title, "BOTTOMLEFT"}, {0, 10, 0, 16}, "")
	self.controls.apiStatus.label = function()
		if self.geminiAPI:IsConfigured() then
			return "^x00FF00[OK] ^7API Key Configured"
		else
			return "^xFF0000[X] ^7API Key Not Configured - Please add your key in Options"
		end
	end
	t_insert(self.controls, self.controls.apiStatus)

	-- Instructions
	self.controls.instructions1 = new("LabelControl", {"TOPLEFT", self.controls.apiStatus, "BOTTOMLEFT"}, {0, 15, 0, 16}, "^7Describe the build you want to create. Be specific about:")
	t_insert(self.controls, self.controls.instructions1)
	
	self.controls.instructions2 = new("LabelControl", {"TOPLEFT", self.controls.instructions1, "BOTTOMLEFT"}, {10, 5, 0, 16}, "^7- Main skill(s) you want to use")
	t_insert(self.controls, self.controls.instructions2)
	
	self.controls.instructions3 = new("LabelControl", {"TOPLEFT", self.controls.instructions2, "BOTTOMLEFT"}, {0, 2, 0, 16}, "^7- Damage type (physical, elemental, chaos, etc.)")
	t_insert(self.controls, self.controls.instructions3)
	
	self.controls.instructions4 = new("LabelControl", {"TOPLEFT", self.controls.instructions3, "BOTTOMLEFT"}, {0, 2, 0, 16}, "^7- Defense strategy (life, energy shield, evasion, armor, etc.)")
	t_insert(self.controls, self.controls.instructions4)
	
	self.controls.instructions5 = new("LabelControl", {"TOPLEFT", self.controls.instructions4, "BOTTOMLEFT"}, {0, 2, 0, 16}, "^7- Playstyle (melee, ranged, spellcaster, minions, etc.)")
	t_insert(self.controls, self.controls.instructions5)

	-- Build Request Input (larger text area)
	self.controls.requestLabel = new("LabelControl", {"TOPLEFT", self.controls.instructions5, "BOTTOMLEFT"}, {-10, 20, 0, 16}, "^7Your Build Request:")
	t_insert(self.controls, self.controls.requestLabel)
	self.controls.buildRequest = new("ResizableEditControl", {"TOPLEFT", self.controls.requestLabel, "BOTTOMLEFT"}, {0, 5, 600, 100}, self.buildRequest, nil, nil, nil, function(buf)
		self.buildRequest = buf
	end, 16)
	t_insert(self.controls, self.controls.buildRequest)

	-- Generate Button
	self.controls.generateButton = new("ButtonControl", {"TOPLEFT", self.controls.buildRequest, "BOTTOMLEFT"}, {0, 10, 150, 24}, "Generate Build", function()
		self:GenerateBuild()
	end)
	self.controls.generateButton.enabled = function()
		return self.geminiAPI:IsConfigured() and not self.isGenerating and self.buildRequest:match("%S")
	end
	t_insert(self.controls, self.controls.generateButton)

	-- Get API Key Button
	self.controls.getApiKeyButton = new("ButtonControl", {"LEFT", self.controls.generateButton, "RIGHT"}, {10, 0, 150, 24}, "Get API Key", function()
		OpenURL("https://aistudio.google.com/app/apikey")
	end)
	self.controls.getApiKeyButton.tooltipText = "Opens Google AI Studio to get your free Gemini API key"
	t_insert(self.controls, self.controls.getApiKeyButton)

	-- Clear Button
	self.controls.clearButton = new("ButtonControl", {"LEFT", self.controls.getApiKeyButton, "RIGHT"}, {10, 0, 100, 24}, "Clear", function()
		self.buildRequest = ""
		self.controls.buildRequest.buf = ""
		self.generatedBuildData = nil
		self.errorMessage = nil
	end)
	t_insert(self.controls, self.controls.clearButton)

	-- Status Label
	self.controls.statusLabel = new("LabelControl", {"TOPLEFT", self.controls.generateButton, "BOTTOMLEFT"}, {0, 15, 0, 16}, "")
	self.controls.statusLabel.label = function()
		if self.isGenerating then
			return "^xFFFF00Generating build... Please wait..."
		elseif self.errorMessage then
			return "^xFF0000Error: " .. self.errorMessage
		elseif self.generatedBuildData then
			return "^x00FF00Build generated successfully!"
		else
			return ""
		end
	end
	t_insert(self.controls, self.controls.statusLabel)

	-- Results Section
	self.controls.resultsSection = new("Control", {"TOPLEFT", self.controls.statusLabel, "BOTTOMLEFT"}, {0, 10, 650, 400})
	self.controls.resultsSection.shown = function()
		return self.generatedBuildData ~= nil
	end
	t_insert(self.controls, self.controls.resultsSection)
	self.controls.resultsSection.Draw = function(control)
		if not self.generatedBuildData then return end
		
		local x, y = control:GetPos()
		local buildData = self.generatedBuildData

		-- Draw background
		SetDrawColor(0.1, 0.1, 0.1)
		DrawImage(nil, x, y, 650, 400)
		SetDrawColor(0.2, 0.2, 0.2)
		DrawImage(nil, x+1, y+1, 648, 398)

		-- Draw content
		local lineY = y + 10
		local lineHeight = 16
		
		SetDrawColor(1, 1, 1)
		DrawString(x+10, lineY, "LEFT", 18, "VAR", "^xFFD700" .. (buildData.buildName or "Generated Build"))
		lineY = lineY + 25

		DrawString(x+10, lineY, "LEFT", 14, "VAR", "^7Class: ^xADD8E6" .. (buildData.class or "N/A"))
		lineY = lineY + lineHeight
		
		DrawString(x+10, lineY, "LEFT", 14, "VAR", "^7Ascendancy: ^xADD8E6" .. (buildData.ascendancy or "None"))
		lineY = lineY + lineHeight
		
		DrawString(x+10, lineY, "LEFT", 14, "VAR", "^7Level: ^xADD8E6" .. (buildData.level or 90))
		lineY = lineY + lineHeight + 5

		if buildData.mainSkills and #buildData.mainSkills > 0 then
			DrawString(x+10, lineY, "LEFT", 14, "VAR", "^7Main Skills: ^xADD8E6" .. table.concat(buildData.mainSkills, ", "))
			lineY = lineY + lineHeight
		end

		if buildData.keystonePassives and #buildData.keystonePassives > 0 then
			lineY = lineY + 5
			DrawString(x+10, lineY, "LEFT", 14, "VAR", "^7Key Passives:")
			lineY = lineY + lineHeight
			for _, keystone in ipairs(buildData.keystonePassives) do
				DrawString(x+20, lineY, "LEFT", 13, "VAR", "^xADD8E6- " .. keystone)
				lineY = lineY + lineHeight
			end
		end

		if buildData.explanation then
			lineY = lineY + 5
			DrawString(x+10, lineY, "LEFT", 14, "VAR", "^7Build Concept:")
			lineY = lineY + lineHeight
			-- Wrap text for explanation
			local words = {}
			for word in buildData.explanation:gmatch("%S+") do
				table.insert(words, word)
			end
			local line = ""
			for _, word in ipairs(words) do
				if DrawStringWidth(13, "VAR", line .. " " .. word) > 620 then
					DrawString(x+20, lineY, "LEFT", 13, "VAR", "^7" .. line)
					lineY = lineY + lineHeight
					line = word
				else
					line = line == "" and word or line .. " " .. word
				end
			end
			if line ~= "" then
				DrawString(x+20, lineY, "LEFT", 13, "VAR", "^7" .. line)
			end
		end
	end

	-- Auto-allocate checkbox
	self.autoAllocateNodes = true
	self.controls.autoAllocateCheck = new("CheckBoxControl", {"TOPLEFT", self.controls.resultsSection, "BOTTOMLEFT"}, {0, 10, 20}, "^7Auto-allocate passive nodes:", function(state)
		self.autoAllocateNodes = state
	end)
	self.controls.autoAllocateCheck.state = true
	self.controls.autoAllocateCheck.shown = function()
		return self.generatedBuildData ~= nil
	end
	self.controls.autoAllocateCheck.tooltipText = "Automatically allocate keystones and notables recommended by AI.\nThis will attempt to path to each node efficiently."
	t_insert(self.controls, self.controls.autoAllocateCheck)

	-- Apply Button
	self.controls.applyButton = new("ButtonControl", {"TOPLEFT", self.controls.autoAllocateCheck, "BOTTOMLEFT"}, {0, 8, 150, 24}, "Apply to Build", function()
		self:ApplyGeneratedBuild()
	end)
	self.controls.applyButton.shown = function()
		return self.generatedBuildData ~= nil
	end
	t_insert(self.controls, self.controls.applyButton)

	-- Export Button
	self.controls.exportButton = new("ButtonControl", {"LEFT", self.controls.applyButton, "RIGHT"}, {10, 0, 150, 24}, "Copy to Clipboard", function()
		local json = require("dkjson")
		Copy(json.encode(self.generatedBuildData, {indent = true}))
		self:OpenMessagePopup("Exported", "Build data copied to clipboard!")
	end)
	self.controls.exportButton.shown = function()
		return self.generatedBuildData ~= nil
	end
	t_insert(self.controls, self.controls.exportButton)
end)

function AIBuildTabClass:GenerateBuild()
	if not self.geminiAPI:IsConfigured() then
		self.errorMessage = "API key not configured"
		return
	end

	if not self.buildRequest or self.buildRequest == "" then
		self.errorMessage = "Please enter a build request"
		return
	end

	self.isGenerating = true
	self.errorMessage = nil
	self.generatedBuildData = nil

	ConPrintf("Starting AI build generation...")

	self.geminiAPI:GenerateBuild(self.buildRequest, function(success, result)
		self.isGenerating = false
		
		if success then
			self.generatedBuildData = result
			self.errorMessage = nil
			ConPrintf("Build generation successful!")
		else
			self.errorMessage = result
			ConPrintf("Build generation failed: %s", result)
		end
	end)
end

function AIBuildTabClass:ApplyGeneratedBuild()
	if not self.generatedBuildData then
		return
	end

	local success, report = self.geminiAPI:ApplyBuildData(self.build, self.generatedBuildData, self.autoAllocateNodes)
	
	if success then
		local message = "Build applied successfully!\n\n"
		
		if self.autoAllocateNodes and report then
			message = message .. "^xFFD700Passive Tree Allocation:\n"
			if #report.allocated > 0 then
				message = message .. "^x00FF00[OK] Allocated " .. #report.allocated .. " nodes (" .. report.pointsUsed .. " points used)\n"
				for _, nodeName in ipairs(report.allocated) do
					message = message .. "  - " .. nodeName .. "\n"
				end
			end
			
			-- Show ascendancy allocations
			if report.ascendancyAllocated and #report.ascendancyAllocated > 0 then
				local ascPoints = report.ascendancyPointsUsed or #report.ascendancyAllocated
				message = message .. "\n^x9966FF[OK] Ascendancy (" .. ascPoints .. "/8 points):\n"
				for _, nodeName in ipairs(report.ascendancyAllocated) do
					message = message .. "  - " .. nodeName .. "\n"
				end
			end
			
			if #report.notFound > 0 then
				message = message .. "\n^xFFFF00[!] Could not find " .. #report.notFound .. " nodes:\n"
				for _, nodeName in ipairs(report.notFound) do
					message = message .. "  - " .. nodeName .. "\n"
				end
			end
			if #report.failed > 0 then
				message = message .. "\n^xFF0000[X] Failed to allocate " .. #report.failed .. " nodes:\n"
				for _, nodeName in ipairs(report.failed) do
					message = message .. "  - " .. nodeName .. "\n"
				end
			end
			
			-- Show ascendancy failures
			if report.ascendancyFailed and #report.ascendancyFailed > 0 then
				message = message .. "\n^xFF6600[X] Failed ascendancy nodes " .. #report.ascendancyFailed .. ":\n"
				for _, nodeName in ipairs(report.ascendancyFailed) do
					message = message .. "  - " .. nodeName .. "\n"
				end
			end
			message = message .. "\n"
		end
		
		message = message .. "^7Next steps:\n"
		if not self.autoAllocateNodes then
			message = message .. "- Allocate passive tree nodes manually\n"
		else
			message = message .. "- Review allocated nodes in Tree tab\n"
			message = message .. "- ^xFFD700Leveling order numbers are shown on nodes!^7\n"
		end
		message = message .. "- Add gems and configure skill groups\n"
		message = message .. "- Select appropriate gear\n"
		message = message .. "\nCheck the other tabs to complete your build.\n"
		message = message .. "^8Tip: Toggle 'Show Leveling Order' in Tree tab to show/hide node order."
		
		self:OpenMessagePopup("Success", message)
		self.build.buildFlag = true
	else
		self.errorMessage = "Failed to apply build data"
	end
end

function AIBuildTabClass:OpenMessagePopup(title, message)
	-- Count lines in message to calculate popup height
	local lineCount = 1
	for _ in message:gmatch("\n") do
		lineCount = lineCount + 1
	end
	
	-- Calculate dimensions
	local lineHeight = 16
	local buttonSpace = 50  -- Space for close button at bottom
	local topPadding = 30   -- Space at top for title
	local contentHeight = lineCount * lineHeight
	local popupWidth = 520
	local maxPopupHeight = 700  -- Increased max height
	
	-- Calculate popup height with room for button
	local popupHeight = contentHeight + buttonSpace + topPadding
	
	-- Cap at max but ensure minimum space
	if popupHeight > maxPopupHeight then
		popupHeight = maxPopupHeight
	end
	
	local controls = {}
	controls.message = new("LabelControl", nil, {0, 20, 0, 16}, message)
	
	-- Close button always at bottom of popup
	controls.close = new("ButtonControl", nil, {0, popupHeight - 40, 80, 20}, "Close", function()
		main:ClosePopup()
	end)
	main:OpenPopup(popupWidth, popupHeight, title, controls, "close")
end

function AIBuildTabClass:Draw(viewPort, inputEvents)
	self.x = viewPort.x
	self.y = viewPort.y
	self.width = viewPort.width
	self.height = viewPort.height

	self:ProcessControlsInput(inputEvents, viewPort)
	self:DrawControls(viewPort)
end

function AIBuildTabClass:Load(xml, dbFileName)
	-- No persistent data to load yet
end

function AIBuildTabClass:Save(xml)
	-- No persistent data to save yet
end

return AIBuildTabClass
