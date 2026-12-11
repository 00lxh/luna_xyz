---- || LOADING CHECK || -----

local getgenv = (getgenv or function() return _G; end);
local cloneref = (cloneref or function(instance: any) return instance end);

local coreGui = cloneref(game:GetService("CoreGui"));

local gethui = (gethui or function() return coreGui; end);
local hasDrawing = typeof(Drawing) == "table";

local Methods, ObjMethods, Registry, Active, Listeners, hidden_ui = {}, {}, {}, {}, {}, gethui();
local luna_ui = hidden_ui:FindFirstChild("luna_ui") or Instance.new("ScreenGui", hidden_ui);

luna_ui.Name = "luna_ui"; luna_ui.DisplayOrder = 999;
luna_ui.IgnoreGuiInset, luna_ui.ResetOnSpawn = true, false;

local debug_print = function(...) if getgenv().luna_xyz_ESP_DEBUG == true then print("[luna.xyz ESP] -", ...); end; end;
local debug_warn = function(...) if getgenv().luna_xyz_ESP_DEBUG == true then warn("[luna.xyz ESP] -", ...); end; end;

----- || SERVICES || -----

local userInputService = cloneref(game:GetService("UserInputService"));
local runService = cloneref(game:GetService("RunService"));

local players = cloneref(game:GetService("Players"));
local currentCamera = workspace.CurrentCamera;

----- || ENV INIT || ------

local LISTENER_KEYS = { filter = true, scope = true, delay = true, Model = true };
local loopConnection, nextIndex = nil, 0;

local R15_BONES = {

	{ "Head", "UpperTorso" }; { "UpperTorso", "LowerTorso" };
	{ "UpperTorso", "LeftUpperArm" }; { "LeftUpperArm", "LeftLowerArm" }; { "LeftLowerArm", "LeftHand" };
	{ "UpperTorso", "RightUpperArm" }; { "RightUpperArm", "RightLowerArm" }; { "RightLowerArm", "RightHand" };
	{ "LowerTorso", "LeftUpperLeg" }; { "LeftUpperLeg", "LeftLowerLeg" }; { "LeftLowerLeg", "LeftFoot" };
	{ "LowerTorso", "RightUpperLeg" }; { "RightUpperLeg", "RightLowerLeg" }; { "RightLowerLeg", "RightFoot" };
};

local R6_BONES = {
	{ "Head", "Torso" }; { "Torso", "Left Arm" }; { "Torso", "Right Arm" };
	{ "Torso", "Left Leg" }; { "Torso", "Right Leg" };
};

local TextFormats = {

	name = function(self)
		return self.Model.Name;
	end;

	displayname = function(self)

		local cached = self._DisplayName;

		if cached == nil then

			local ok, player = pcall(players.GetPlayerFromCharacter, players, self.Model);
			cached = ok and player and player.DisplayName or self.Model.Name;

			self._DisplayName = cached;
		end;

		return cached;
	end;

	health = function(self)

		local hum = self:GetHumanoid();
		return hum and math.floor(hum.Health) or "N/A";
	end;

	maxhealth = function(self)

		local hum = self:GetHumanoid();
		return hum and math.floor(hum.MaxHealth) or "N/A";
	end;

	state = function(self)
		return self._State or "N/A";
	end;

	distance = function(self)
		return math.floor((self._Dist or 0) + 0.5);
	end;

	tool = function(self)

		local tool = self._Tool;

		if tool and tool.Parent == self.Model then return tool.Name; end;
		return "N/A";
	end;
};

local luna_xyz_ESP = {

	Visible = true; ScaleText = true; Rainbow = false; RainbowSpeed = 1;

	Highlights = true; Billboards = true; Distance = true; Tools = true; Extras = true; Box2D = true;
	HealthBars = true; Tracers = false; Skeleton = false; Arrows = false; DistanceFormat = "[%d studs]";

	Defaults = {

		Visible = true; Color = Color3.new(1, 1, 1); MinTextSize = 9; MinImageScale = 0.35;
		ScaleReference = 150; MaxDistance = 5000; TextSize = 14; Padding = 2; PanelWidth = 150;

		FillColor = Color3.new(1, 0, 0); OutlineColor = Color3.new(1, 1, 1);
		FillTransparency = 0.75; OutlineTransparency = 0;

		Highlight = { Enabled = true; DepthMode = Enum.HighlightDepthMode.AlwaysOnTop };
		Tracer = { Enabled = false; Color = Color3.new(1, 1, 1); Thickness = 1; From = "Bottom"; };

		Arrow = {

			Enabled = false; Color = Color3.new(1, 1, 1); Size = 48; CenterOffset = 200;
			Image = "http://www.roblox.com/asset/?id=16368985219"; RotationOffset = -90;
		};

		Box2D = { Enabled = true; Color = Color3.new(1, 1, 1); Thickness = 1; Filled = false; FillTransparency = 0.75; Outline = true; };
		Skeleton = { Enabled = false; Color = Color3.new(1, 1, 1); Thickness = 1; }; HealthBar = { Enabled = false; Color = Color3.new(0, 1, 0); Thickness = 2; Side = "Left"; };
	};
};

local PropCache = setmetatable({}, { __mode = "k" });
luna_xyz_ESP.Instances = Registry;

ObjMethods.__index = function(self, key)
	return ObjMethods[key] or Methods[key];
end;

----- || METHODS || ------

function Methods:Draw(class, nameOrProps, props)

	if not hasDrawing then return nil; end;
	local name;

	if typeof(nameOrProps) == "string" then name = nameOrProps; else
		props = nameOrProps;
	end;

	if name and self._d[name] then return self._d[name]; end;

	local obj = Drawing.new(class);
	obj.Transparency = 1;

	if props then for k, v in pairs(props) do pcall(function() obj[k] = v; end); end; end;
	if name then self._d[name] = obj; end; return obj;
end;

function Methods:SetProperty(obj, key, value)

	local success, result = xpcall(function()

		local cache = PropCache[obj];
		if not cache then cache = {}; PropCache[obj] = cache; end;

		local stored = value == nil and {} or value;
		if cache[key] == stored then return; end;

		cache[key] = stored; obj[key] = value;
		return;

	end, function(err)
		return debug.traceback(tostring(err), 2);
	end);

	if not success then debug_warn(('SetProperty: Property error: %s'):format(tostring(result))); return; end;
	return result;
end;

function Methods:CreateArrow(inst)

	local arrow = Instance.new("ImageLabel", luna_ui);

	arrow.Visible = false; arrow.Size = UDim2.new(0, inst.Arrow.Size, 0, inst.Arrow.Size);
	arrow.SizeConstraint = Enum.SizeConstraint.RelativeYY;

	arrow.AnchorPoint = Vector2.new(0.5, 0.5); arrow.BackgroundTransparency = 1; arrow.BorderSizePixel = 0;
	arrow.Image = inst.Arrow.Image; arrow.ImageColor3 = inst.Arrow.Color or inst.Color;
	return arrow;
end;

function Methods:SafeCallback(Func: (...any) -> ...any, ...: any)

	if not (Func and typeof(Func) == "function") then
		return;
	end;

	local Result = table.pack(xpcall(Func, function(Error)

		task.defer(error, debug.traceback(Error, 2));
		return Error;	
	end, ...));

	if not Result[1] then return nil; end;
	return table.unpack(Result, 2, Result.n);
end;

function Methods:GetPrimaryPart(obj)

	if typeof(obj) ~= "Instance" then return nil; end;
	if obj:IsA("BasePart") then return obj; end;

	if obj:IsA("Model") then return obj.PrimaryPart or obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart", true); end;
	return nil;
end;

function Methods:GetHumanoid()

	local humanoid = self.Humanoid;
	if humanoid and humanoid.Parent then return humanoid; end;

	if self.Model:IsA("Model") then

		humanoid = self.Model:FindFirstChildOfClass("Humanoid"); self.Humanoid = humanoid;
		return humanoid;
	end;

	return nil;
end;

function Methods:GetBounds(root)

	local rp = root.Position;
	local hum = self:GetHumanoid();

	if hum then

		local half, leg = root.Size.Y / 2, self:GetPart("Left Leg");
		local hip = leg and leg.Size.Y or hum.HipHeight;

		return Vector3.new(rp.X, rp.Y + half * 2, rp.Z), Vector3.new(rp.X, rp.Y - half - hip, rp.Z);
	end;

	local model = self.Model;
	local cf, size = Vector3.zero, Vector3.zero;

	if model:IsA("Model") then cf, size = model:GetBoundingBox(); else cf, size = model.CFrame, model.Size; end;
	local p, up = cf.Position, Vector3.new(0, size.Y / 2, 0); return p + up, p - up, cf, size;
end;

function Methods:GetPart(n)

	local part = self._PartCache[n];
	if part and part.Parent then return part; end;

	part = self.Model:FindFirstChild(n);
	self._PartCache[n] = part;

	return part;
end;

function Methods:GetPanel()

	local panel = self._Panel;
	if panel then return panel; end;

	panel = Instance.new("Frame");

	panel.BackgroundTransparency, panel.BorderSizePixel = 1, 0;
	panel.AutomaticSize, panel.Size = Enum.AutomaticSize.Y, UDim2.fromOffset(self.PanelWidth, 0);

	panel.Parent = luna_ui;
	panel.Visible = false;

	local layout = Instance.new("UIListLayout")

	layout.FillDirection, layout.HorizontalAlignment = Enum.FillDirection.Vertical, Enum.HorizontalAlignment.Left;
	layout.SortOrder, layout.Padding, layout.Parent = Enum.SortOrder.LayoutOrder, UDim.new(0, self.Padding), panel;

	self._Panel, self._Layout = panel, layout;
	return panel;
end;

function Methods:IsRobloxAsset(str)

	if typeof(str) == "number" then return true; end;
	if typeof(str) ~= "string" then return false; end;

	local s = str:lower();
	return s:match("^rbxassetid://") ~= nil or s:match("^rbxasset://") ~= nil or s:match("^rbxthumb://") ~= nil or s:match("^%d+$") ~= nil or s:find("roblox%.com/asset", 1) ~= nil;
end;

function Methods:NormalizeRobloxAsset(url)

	local value = tostring(url);
	if value:match("^%d+$") then return ('rbxassetid://%s'):format(value); end;

	return url;
end;

function Methods:GetCustomAsset(url)

	if not (getcustomasset and isfolder and makefolder and isfile and writefile and readfile) then return ""; end;

	local image_data, image_name = game:HttpGet(url), url:match("/([^/?#]+)%?") or url:match("/([^/?#]+)$");
	if not isfolder("luna_esp_cache") then makefolder("luna_esp_cache") end;

	local image_path = ("luna_esp_cache/%s"):format(image_name);
	local image_instance = isfile(image_path) and getcustomasset(image_path);

	if not image_instance then writefile(image_path, image_data); image_instance = getcustomasset(image_path); end;
	return image_instance;
end;

function Methods:HideOnScreen()

	self:SetProperty(self._Highlight, "Enabled", false); self:SetProperty(self._Highlight, "Adornee", nil);
	self:SetProperty(self._LabelTop, "Visible", false); self:SetProperty(self._LabelBottom, "Visible", false);

	if self._Panel then self:SetProperty(self._Panel, "Visible", false); end; self:HideSkeleton(1);

	for _type, draw in self._d do if _type ~= "Skel" then self:SetProperty(draw, "Visible", false); end; end;
	for _, extra in self._Extras do if extra.Kind == "Label" and extra.Drawing then self:SetProperty(extra.Drawing, "Visible", false); end; end;
end;

function Methods:HideSkeleton(from)

	local pool = self._d.Skel;
	for i = from or 1, #pool do self:SetProperty(pool[i], "Visible", false); end;
end;

function Methods:AttachExtra(obj)

	self._ExtraOrder += 1;

	if obj.Instance then obj.Instance.LayoutOrder = self._ExtraOrder; obj.Instance.Parent = self:GetPanel(); end;
	table.insert(self._Extras, obj);
end

function Methods:RemoveExtra(obj)

	if obj.Removed then return; end;
	obj.Removed = true;

	local idx = table.find(self._Extras, obj);
	if idx then table.remove(self._Extras, idx); end;

	if obj.Instance then pcall(function() obj.Instance:Destroy(); end); end;
	if obj.Drawing then pcall(function() obj.Drawing:Destroy(); end); end;
end;

function Methods:WrapText(d, text, maxWidth)

	local function fits(s)

		d.Text = s;
		return d.TextBounds.X <= maxWidth;
	end;

	local lines = {};

	for paragraph in (text .. "\n"):gmatch("(.-)\n") do

		local line = "";

		for word in paragraph:gmatch("%S+") do

			local candidate = line == "" and word or (line .. " " .. word);
			if fits(candidate) then line = candidate; continue; end;

			if line ~= "" then table.insert(lines, line); line = ""; end;
			if fits(word) then line = word; continue; end;

			local chunk = "";

			for ch in word:gmatch(utf8.charpattern) do
				if chunk == "" or fits(chunk .. ch) then chunk ..= ch; else table.insert(lines, chunk); chunk = ch; end;
			end;

			line = chunk;
		end;

		table.insert(lines, line);
	end;

	return table.concat(lines, "\n");
end;

function Methods:FormatText(template)

	template = tostring(template);
	if not template:find("{", 1, true) then return template; end;

	return (template:gsub("{([%w_]+)}", function(key)

		local resolver = TextFormats[(key:lower():gsub("_", ""))];

		if resolver then return tostring(resolver(self)); end;
		return template;
	end));
end;

function Methods:ScaleSize(base, scale)

	local minSize = math.min(self.MinTextSize or 9, base);
	return math.clamp(math.floor(base * scale + 0.5), minSize, base);
end;

function Methods:Merge(base, over)

	local out = {};

	for k, v in base do out[k] = typeof(v) == "table" and Methods:Merge(v, {}) or v; end;
	if not over then return out; end;

	for k, v in over do
		if typeof(v) == "table" and typeof(out[k]) == "table" then out[k] = Methods:Merge(out[k], v) else out[k] = v; end;
	end;

	return out;
end;

function Methods:HealthColor(frac)

	frac = math.clamp(frac, 0, 1);
	local hue;

	if frac >= 0.5 then hue = 60 + (frac - 0.5) / 0.5 * 60; else hue = 60 * (frac / 0.5) ^ 1.4; end;
	return Color3.fromHSV(hue / 360, 1, 1);
end;

function Methods:ProjectBox(cam, topW, bottomW, bcf, bsize)

	if not bcf then

		local t, b = cam:WorldToViewportPoint(topW), cam:WorldToViewportPoint(bottomW);
		if t.Z <= 0 or b.Z <= 0 then return nil; end;

		local h = math.floor(math.abs(b.Y - t.Y));
		if h < 2 then return nil; end;

		local w = math.floor(h * 0.66);
		return Vector2.new(math.floor((t.X + b.X) / 2 - w / 2), math.floor(math.min(t.Y, b.Y))), Vector2.new(w, h);
	end;

	local hs = bsize / 2;
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge;

	for x = -1, 1, 2 do
		for y = -1, 1, 2 do
			for z = -1, 1, 2 do

				local viewportPoint = cam:WorldToViewportPoint(bcf:PointToWorldSpace(Vector3.new(hs.X * x, hs.Y * y, hs.Z * z)));

				if viewportPoint.Z <= 0 then return nil; end; if viewportPoint.X < minX then minX = viewportPoint.X; end; if viewportPoint.Y < minY then minY = viewportPoint.Y; end;
				if viewportPoint.X > maxX then maxX = viewportPoint.X; end; if viewportPoint.Y > maxY then maxY = viewportPoint.Y; end;
			end;
		end;
	end;

	return Vector2.new(math.floor(minX), math.floor(minY)), Vector2.new(math.floor(maxX - minX), math.floor(maxY - minY));
end;

------ || OBJECT METHODS || ------

function ObjMethods:_Update()

	local Viewport, Center = currentCamera.ViewportSize, currentCamera.ViewportSize / 2;
	local Rainbow = luna_xyz_ESP.Rainbow and Color3.fromHSV((os.clock() * 0.25 * luna_xyz_ESP.RainbowSpeed) % 1, 1, 1) or nil;

	local root = self._Root;

	if not root or not root:IsDescendantOf(game) then

		root = self:GetPrimaryPart(self.Model);
		self._Root = root;
	end;

	local active = luna_xyz_ESP.Visible and self.Visible and root ~= nil and root.Parent ~= nil;
	local dist = 0;

	if active then

		dist = (root.Position - currentCamera.CFrame.Position).Magnitude;
		active = dist <= self.MaxDistance;
	end;

	if not active then

		self:HideOnScreen();

		self._Hidden = true; self._OffHidden = true;
		if self._Arrow then self:SetProperty(self._Arrow, "Visible", false); end;

		return;
	end;

	self._Hidden = false; self._Dist = dist;
	self._State = "N/A";

	if typeof(self.GetState) == "function" then

		local result = self:SafeCallback(self.GetState, self);
		self._State = tostring(result);
	end;

	local rv, onScreen = currentCamera:WorldToViewportPoint(root.Position);

	local tr, ar, bx, hb, sk = self.Tracer, self.Arrow, self.Box2D, self.HealthBar, self.Skeleton;
	local rb = Rainbow; local baseColor = rb or self.Color;

	if luna_xyz_ESP.Arrows and ar.Enabled and not onScreen then

		local arrow = self._Arrow;
		if not arrow then arrow = self:CreateArrow(self); self._Arrow = arrow; end;

		local dir = Vector2.new(rv.X, rv.Y) - Center;

		if rv.Z < 0 then dir = -dir; end;
		dir = dir.Magnitude > 1e-3 and dir.Unit or Vector2.new(0, -1);

		local radius = math.min(ar.CenterOffset, math.min(Viewport.X, Viewport.Y) / 2 - ar.Size / 2);
		local size, position = ar.Size, Center + dir * radius;

		self:SetProperty(arrow, "Size", UDim2.new(0, size, 0, size)); self:SetProperty(arrow, "Position", UDim2.fromOffset(position.X, position.Y));
		self:SetProperty(arrow, "Rotation", math.deg(math.atan2(dir.Y, dir.X)) + ar.RotationOffset); self:SetProperty(arrow, "Image", ar.Image);
		self:SetProperty(arrow, "ImageColor3", rb or ar.Color or self.Color); self:SetProperty(arrow, "Visible", true);

	elseif self._Arrow then
		self:SetProperty(self._Arrow, "Visible", false);
	end;

	if not onScreen then

		self._OffHidden = true; self:HideOnScreen();
		return;
	end;

	self._OffHidden = false;

	local highlightConfig, hl = self.Highlight, self._Highlight;
	local highlightOn = luna_xyz_ESP.Highlights and highlightConfig.Enabled;

	self:SetProperty(hl, "Enabled", highlightOn and true or false);

	if highlightOn then

		self:SetProperty(hl, "Adornee", self.Model); self:SetProperty(hl, "DepthMode", highlightConfig.DepthMode);
		self:SetProperty(hl, "FillColor", rb or self.FillColor or self.Color); self:SetProperty(hl, "OutlineColor", rb or self.OutlineColor or self.Color);
		self:SetProperty(hl, "FillTransparency", self.FillTransparency); self:SetProperty(hl, "OutlineTransparency", self.OutlineTransparency);

	else
		self:SetProperty(hl, "Adornee", nil);
	end;

	if not hasDrawing then return; end;
	local topW, bottomW, bcf, bsize = self:GetBounds(root);

	local tracerOn, box2dOn, healthBarOn, skeletonOn = luna_xyz_ESP.Tracers and tr.Enabled, luna_xyz_ESP.Box2D and bx.Enabled, luna_xyz_ESP.HealthBars and hb.Enabled, luna_xyz_ESP.Skeleton and sk.Enabled;
	local hasExtras = luna_xyz_ESP.Extras and #self._Extras > 0;

	local pos, size = nil, nil;

	if box2dOn or healthBarOn or tracerOn or hasExtras then
		pos, size = self:ProjectBox(currentCamera, topW, bottomW, bcf, bsize);
	end;

	if not pos or not size then

		self._OffHidden = true; self:HideOnScreen();
		return;
	end;

	self._OffHidden = false;

	local scale = 1;

	if luna_xyz_ESP.ScaleText and self.ScaleText ~= false then
		scale = math.clamp((self.ScaleDistance or 60) / math.max(dist, 1), 0, 1);
	end;

	local ts = self:ScaleSize(self.TextSize, scale);

	if hasExtras then

		local gap = (healthBarOn and hb.Side == "Right") and 10 or 6;
		local px, cursorY, hasImages = pos.X + size.X + gap, pos.Y, false;

		for _, extra in self._Extras do

			if extra.Kind == "Label" then

				if extra.Drawing and extra.Visible then

					local raw = self:FormatText(extra.Template);
					local sz, width = self:ScaleSize(extra.TextSize or self.TextSize, scale), extra.MaxWidth or self.PanelWidth;

					if raw ~= extra.LastRaw or sz ~= extra.LastSize or width ~= extra.LastWidth then

						extra.LastRaw, extra.LastSize, extra.LastWidth = raw, sz, width;
						self:SetProperty(extra.Drawing, "Size", sz); self:SetProperty(extra.Drawing, "Text", (extra.Wrap ~= false) and self:WrapText(extra.Drawing, raw, width) or raw);
					end;

					self:SetProperty(extra.Drawing, "Color", extra.Color or baseColor); self:SetProperty(extra.Drawing, "Position", Vector2.new(px, cursorY));
					self:SetProperty(extra.Drawing, "Visible", true); cursorY += extra.Drawing.TextBounds.Y + self.Padding;

				elseif extra.Drawing then
					self:SetProperty(extra.Drawing, "Visible", false);
				end;

			elseif extra.Kind == "Image" then

				hasImages = true;

				local obj = extra.Instance;

				local imgScale = math.max(scale, self.MinImageScale or 0.35);
				local base = extra.Size;

				local w = math.max(1, math.floor(base.X.Offset * imgScale + 0.5));
				local h = math.max(1, math.floor(base.Y.Offset * imgScale + 0.5));

				self:SetProperty(obj, "Visible", extra.Visible); self:SetProperty(obj, "Size", UDim2.fromOffset(w, h));
				self:SetProperty(obj, "ImageColor3", extra.Color or baseColor);
			end;
		end;

		if self._Panel then

			if hasImages then

				self:SetProperty(self._Layout, "Padding", UDim.new(0, self.Padding)); self:SetProperty(self._Panel, "Size", UDim2.fromOffset(self.PanelWidth, 0));
				self:SetProperty(self._Panel, "Position", UDim2.fromOffset(px, cursorY)); self:SetProperty(self._Panel, "Visible", true);

			else

				self:SetProperty(self._Panel, "Visible", false);
			end;
		end;

	else

		for _, extra in self._Extras do
			if extra.Kind == "Label" and extra.Drawing then self:SetProperty(extra.Drawing, "Visible", false); end;
		end;

		if self._Panel then self:SetProperty(self._Panel, "Visible", false); end;
	end;

	--// Top Text

	local shownTracer, shownBox, shownHB, shownSkel = false, false, false, false;
	local _LabelTop = self._LabelTop;

	self:SetProperty(_LabelTop, "Visible", luna_xyz_ESP.Billboards);

	if luna_xyz_ESP.Billboards then

		self:SetProperty(_LabelTop, "Color", baseColor); self:SetProperty(_LabelTop, "Size", ts);
		self:SetProperty(_LabelTop, "Center", true); self:SetProperty(_LabelTop, "Position", Vector2.new(pos.X + size.X / 2, pos.Y - 20));

		local nameText = self:FormatText(self.Name);

		if nameText ~= self._TextTop then
			self._TextTop = nameText; _LabelTop.Text = nameText;
		end;
	end;

	--// Bottom Text

	local tool = luna_xyz_ESP.Tools and self._Tool;
	local _LabelBottom, bottomText = self._LabelBottom, "";

	if luna_xyz_ESP.Distance then
		bottomText = string.format(luna_xyz_ESP.DistanceFormat, math.floor(dist + 0.5));
	end;

	if tool and tool.Parent == self.Model then
		bottomText = (bottomText ~= "" and (bottomText .. "\n") or "") .. tool.Name;
	end;

	self:SetProperty(_LabelBottom, "Visible", bottomText ~= "");

	if bottomText ~= "" then

		self:SetProperty(_LabelBottom, "Color", baseColor); self:SetProperty(_LabelBottom, "Size", ts);
		self:SetProperty(_LabelBottom, "Center", true); self:SetProperty(_LabelBottom, "Position", Vector2.new(pos.X + size.X / 2, pos.Y + size.Y + 5));

		if bottomText ~= self._TextBottom then
			self._TextBottom = bottomText; _LabelBottom.Text = bottomText;
		end;
	end;

	--// Box 2D

	if box2dOn and pos then

		local box2d = self:Draw("Square", "Box2D", { ZIndex = 2; });
		local box2DOutline = self:Draw("Square", "Box2DOutline", { ZIndex = 1; Color = Color3.new(0, 0, 0); });

		if box2d then

			self:SetProperty(box2d, "Position", pos); self:SetProperty(box2d, "Size", size);
			self:SetProperty(box2d, "Color", rb or bx.Color or self.Color); self:SetProperty(box2d, "Thickness", bx.Thickness);
			self:SetProperty(box2d, "Filled", bx.Filled); self:SetProperty(box2d, "Transparency", bx.Filled and (1 - bx.FillTransparency) or 1); self:SetProperty(box2d, "Visible", true);

			if box2DOutline and bx.Outline then

				self:SetProperty(box2DOutline, "Position", pos); self:SetProperty(box2DOutline, "Size", size);
				self:SetProperty(box2DOutline, "Thickness", bx.Thickness + 2); self:SetProperty(box2DOutline, "Filled", false); self:SetProperty(box2DOutline, "Visible", true);

			else
				self:SetProperty(box2DOutline, "Visible", false);
			end;

			shownBox = true;
		end;
	end;

	--// Health Bar

	if healthBarOn and pos then

		local hum = self:GetHumanoid();

		if hum and hum.MaxHealth > 0 then

			local frac = math.clamp(hum.Health / hum.MaxHealth, 0, 1);
			local bottom, top, x = pos.Y + size.Y, pos.Y, hb.Side == "Right" and (pos.X + size.X + 4) or (pos.X - 4);

			local healthBar = self:Draw("Line", "HealthBar", { ZIndex = 1; Color = Color3.new(0, 0, 0); });
			local healthFill = self:Draw("Line", "HealthFill", { ZIndex = 2; });

			if healthBar and healthFill then

				self:SetProperty(healthBar, "From", Vector2.new(x, bottom + 1)); self:SetProperty(healthBar, "To", Vector2.new(x, top - 1));
				self:SetProperty(healthBar, "Thickness", hb.Thickness + 2); self:SetProperty(healthBar, "Visible", true);

				self:SetProperty(healthFill, "From", Vector2.new(x, bottom)); self:SetProperty(healthFill, "To", Vector2.new(x, bottom - size.Y * frac));
				self:SetProperty(healthFill, "Thickness", hb.Thickness); self:SetProperty(healthFill, "Color", --[[hb.Color or]] self:HealthColor(frac));

				self:SetProperty(healthFill, "Visible", true);
				shownHB = true;
			end;
		end;
	end;

	--// Tracer

	if tracerOn then

		local Tracer, from = self:Draw("Line", "Tracer"), nil;

		if Tracer then

			if tr.From == "Center" then from = Center; elseif tr.From == "Mouse" then

				from = userInputService:GetMouseLocation();

			elseif tr.From == "Top" then from = Vector2.new(Center.X, 0); else

				from = Vector2.new(Center.X, Viewport.Y);
			end;

			self:SetProperty(Tracer, "From", from); self:SetProperty(Tracer, "To", pos and Vector2.new(pos.X + size.X / 2, pos.Y + size.Y) or Vector2.new(rv.X, rv.Y));
			self:SetProperty(Tracer, "Color", rb or tr.Color or self.Color); self:SetProperty(Tracer, "Thickness", tr.Thickness); self:SetProperty(Tracer, "Visible", true);

			shownTracer = true;
		end;
	end;

	--// Skeleton

	if skeletonOn and self.Model:IsA("Model") then

		local bones = self._Bones;

		if not bones then

			if self.Model:FindFirstChild("UpperTorso") then bones = R15_BONES;
			elseif self.Model:FindFirstChild("Torso") then bones = R6_BONES; end;

			self._Bones = bones;
		end;

		if bones then

			local pool = self._d.Skel;
			local color = rb or sk.Color or self.Color;

			for i = 1, #bones do

				local line = pool[i];

				if line == nil then
					line = self:Draw("Line") or false; pool[i] = line;
				end;

				local a, b = self:GetPart(bones[i][1]), self:GetPart(bones[i][2]);

				if line and a and b then

					local va, vb, vps = currentCamera:WorldToViewportPoint(a.Position), currentCamera:WorldToViewportPoint(b.Position), currentCamera.ViewportSize;
					local visible = va.Z > 0 and vb.Z > 0 and va.X >= 0 and va.X <= vps.X and va.Y >= 0 and va.Y <= vps.Y and vb.X >= 0 and vb.X <= vps.X and vb.Y >= 0 and vb.Y <= vps.Y;

					if visible then

						self:SetProperty(line, "From", Vector2.new(va.X, va.Y)); self:SetProperty(line, "To", Vector2.new(vb.X, vb.Y));
						self:SetProperty(line, "Color", color); self:SetProperty(line, "Thickness", sk.Thickness); self:SetProperty(line, "Visible", true);

					else
						self:SetProperty(line, "Visible", false);
					end;

				else
					self:SetProperty(line, "Visible", false);
				end;
			end;

			self:HideSkeleton(#bones + 1);
			shownSkel = true;
		end;
	end;

	local draws = self._d;

	if not shownBox and draws.Box2D then self:SetProperty(draws.Box2D, "Visible", false); end; if not shownBox and draws.Box2DOutline then  self:SetProperty(draws.Box2DOutline, "Visible", false); end;
	if not shownHB and draws.HealthBar then self:SetProperty(draws.HealthBar, "Visible", false); end; if not shownHB and draws.HealthFill then self:SetProperty(draws.HealthFill, "Visible", false); end;

	if not shownTracer and draws.Tracer then self:SetProperty(draws.Tracer, "Visible", false); end; if not shownSkel then self:HideSkeleton(1); end;
end;

function ObjMethods:Destroy()

	if self.Destroyed then return; end;

	self.Destroyed = true;  self.Visible = false; Active[self] = nil;
	if Registry[self.Model] == self then Registry[self.Model] = nil; end;

	for _, c in ipairs(self._Connections) do pcall(function() c:Disconnect(); end); end;
	table.clear(self._Connections); self:ClearExtras();

	if self._Highlight then
		self._Highlight:Destroy(); self._Highlight = nil;
	end;

	if self._LabelTop then
		self._LabelTop:Destroy(); self._LabelTop = nil;
	end;

	if self._LabelBottom then
		self._LabelBottom:Destroy(); self._LabelBottom = nil;
	end;

	if self._Panel then
		self._Panel:Destroy(); self._Panel = nil; self._Layout = nil;
	end;

	if self._Arrow then
		self._Arrow:Destroy(); self._Arrow = nil;
	end;

	for _type, drawing in self._d do

		if _type == "Skel" then

			for _, line in drawing do
				pcall(function() line:Destroy(); end);
			end;

		elseif drawing then
			pcall(function() drawing:Destroy(); end);
		end;
	end;

	table.clear(self._d); table.clear(self._PartCache);
	self.Humanoid = nil; self._Root = nil; self._Tool = nil;
end;

function ObjMethods:AddLabel(text, options)

	assert(not self.Destroyed, "[luna.xyz ESP] Cannot modify an ESP instance that has been removed");
	assert(hasDrawing, "[luna.xyz ESP] Drawing library not available");

	options = options or {}; local template = tostring(text);

	local drawing = self:Draw("Text", {

		Font = tonumber(options.Font) or 1; Outline = true;
		Color = options.Color or self.Color; Size = options.TextSize or self.TextSize;
	});

	local methods, obj = {}, {

		Kind = "Label"; Owner = self; Drawing = drawing; Template = template; Visible = true;
		Color = options.Color; TextSize = options.TextSize; Wrap = options.Wrap; MaxWidth = options.MaxWidth;
	};

	obj.LastText = self:FormatText(template);
	drawing.Text = obj.LastText;

	function methods:SetText(newText)

		assert(typeof(newText) == "string", ('Invalid argument #1 to "ESP_INSTANCE:SetText" (string expected, got %s)'):format(typeof(newText)));
		assert(not self.Destroyed, "[luna.xyz ESP] Cannot modify an ESP instance that has been removed");

		obj.Template = newText; obj.LastRaw = nil;
	end;

	function methods:Destroy()

		assert(not self.Destroyed, "[luna.xyz ESP] Cannot modify an ESP instance that has been removed");
		self:RemoveExtra(obj);
	end;

	methods.Remove = methods.Destroy;
	self:AttachExtra(obj);

	return methods;
end;

function ObjMethods:AddImage(url, options)

	assert(not self.Destroyed, "[luna.xyz ESP] Cannot modify an ESP instance that has been removed");
	options = options or {}; local template = tostring(url);

	assert(typeof(url) == "string" or typeof(url) == "number", ('Invalid argument #1 to "ESP_INSTANCE:AddImage" (string or number expected, got %s)'):format(typeof(url)));
	assert(options.Size == nil or typeof(options.Size) == "UDim2", ('Invalid argument "Size" to "ESP_INSTANCE:AddImage" (UDim2 expected, got %s)'):format(typeof(options.Size)));

	local IsRobloxAsset = Methods:IsRobloxAsset(template);
	local customImageAsset = not IsRobloxAsset and self:GetCustomAsset(template);

	local image = Instance.new("ImageLabel");
	options.Size = options.Size or UDim2.fromOffset(35, 35);

	if not (IsRobloxAsset and customImageAsset) then
		debug_warn(('file "%s" does not exist'):format(template));
	end;

	image.Size = options.Size; image.BackgroundTransparency, image.BorderSizePixel = 1, 0;
	image.Image = IsRobloxAsset and Methods:NormalizeRobloxAsset(template) or customImageAsset;

	local methods, obj = {}, {

		Kind = "Image"; Owner = self; Instance = image;
		Color = options.Color or Color3.new(1, 1, 1); Size = options.Size or image.Size; Visible = true;
	};

	function methods:SetSize(size)

		assert(typeof(size) == "UDim2", ('Invalid argument #1 to "ESP_INSTANCE:SetSize" (UDim2 expected, got %s)'):format(typeof(size)));
		assert(not self.Destroyed, "[luna.xyz ESP] Cannot modify an ESP instance that has been removed"); obj.Size = size;
	end;

	function methods:SetColor(color)

		assert(typeof(color) == "Color3", ('Invalid argument #1 to "ESP_INSTANCE:SetRoundness" (Color3 expected, got %s)'):format(typeof(color)));
		assert(not self.Destroyed, "[luna.xyz ESP] Cannot modify an ESP instance that has been removed"); obj.Color = color;
	end;

	function methods:Destroy()

		assert(not self.Destroyed, "[luna.xyz ESP] Cannot modify an ESP instance that has been removed");
		self:RemoveExtra(obj);
	end;

	methods.Remove = methods.Destroy;
	self:AttachExtra(obj);

	return methods;
end;

function ObjMethods:ClearExtras()
	for i = #self._Extras, 1, -1 do self:RemoveExtra(self._Extras[i]); end;
end;

function ObjMethods:SetPadding(padding)

	assert(not self.Destroyed, "[luna.xyz ESP] Cannot modify an ESP instance that has been removed");

	self.Padding = math.max(0, tonumber(padding) or 0);
	if self._Layout then self._Layout.Padding = UDim.new(0, self.Padding); end;
end;

function ObjMethods:SetColor(color)

	assert(not self.Destroyed, "[luna.xyz ESP] Cannot modify an ESP instance that has been removed");

	if self.Destroyed then return; end;
	self.Color = color; self.FillColor, self.OutlineColor = nil, nil;

	for _, key in { "Tracer", "Arrow", "Box2D", "Skeleton" } do
		if typeof(self[key]) == "table" then self[key].Color = nil;end;
	end;
end;

function ObjMethods:Show()
	self.Visible = true;
end;

function ObjMethods:Hide()
	self.Visible = false;
end;

function ObjMethods:ToggleVisibility()
	self.Visible = not self.Visible;
end;

ObjMethods.AddText = ObjMethods.AddLabel;
ObjMethods.RemoveExtras = ObjMethods.ClearExtras;

----- || CALLBACKS || ------

function luna_xyz_ESP:Add(config)

	assert(typeof(config) == "table", ('Invalid argument #1 to "luna_xyz_ESP:Add" (table expected, got %s)'):format(typeof(config)));
	assert(typeof(config.Name) == "string", ('Invalid argument "Name" to "luna_xyz_ESP:Add" (string expected, got %s)'):format(typeof(config.Name)));

	assert(typeof(config.Model) == "Instance" and (config.Model:IsA("Model") or config.Model:IsA("BasePart")), ('Invalid argument "Model" to "luna_xyz_ESP:Add" ("Model" or "BasePart" expected, got %s)'):format(tostring(config.Model and config.Model.ClassName or nil)));
	for _, key in { "BeforeRender", "AfterRender", "GetState" } do assert(config[key] == nil or typeof(config[key]) == "function", ('Invalid argument "%s" to "luna_xyz_ESP:Add" (string expected, got %s)'):format(key, typeof(config[key]))); end;

	local existing = Registry[config.Model];
	if existing and not existing.Destroyed then return existing; end;

	local baseConfig = {};

	for k, v in config do baseConfig[k] = v; end;
	for _, key in { "Highlight", "Tracer", "Arrow", "Box2D", "Skeleton", "HealthBar" } do if typeof(baseConfig[key]) == "boolean" then baseConfig[key] = { Enabled = baseConfig[key]; }; end; end;

	local obj = Methods:Merge(luna_xyz_ESP.Defaults, baseConfig);
	nextIndex += 1;

	obj.Model, obj.TextModel = config.Model, config.TextModel;
	obj.Humanoid = config.Humanoid;

	obj.BeforeRender, obj.AfterRender = config.BeforeRender, config.AfterRender
	obj.GetState = config.GetState; obj.GetTool = config.GetTool;

	obj.Padding = math.max(0, tonumber(obj.Padding) or 0);
	obj.Destroyed, obj._Index = false, nextIndex;

	obj._PartCache, obj._Extras, obj._d = {}, {}, { Skel = {} };
	obj._ExtraOrder, obj._Connections = 0, {};

	setmetatable(obj, ObjMethods);

	local Highlight = Instance.new("Highlight", luna_ui);
	Highlight.Enabled = false; obj._Highlight = Highlight;

	obj._LabelTop = obj:Draw("Text", {
		Font = 1; Outline = true; Center = true;
	});

	obj._LabelBottom = obj:Draw("Text", {
		Font = 1; Outline = true; Center = true;
	});

	local function refreshTool()
		if typeof(obj.GetTool) == "function" then
			obj._Tool = Methods:SafeCallback(obj.GetTool, obj.Model);
		end;

		for _, v in obj.Model:GetChildren() do
			if v:IsA("Tool") then obj._Tool = v; break; end;
		end;
	end;

	refreshTool();

	table.insert(obj._Connections, obj.Model.ChildAdded:Connect(refreshTool));
	table.insert(obj._Connections, obj.Model.ChildRemoved:Connect(refreshTool));

	table.insert(obj._Connections, obj.Model.AncestryChanged:Connect(function()
		if not obj.Model:IsDescendantOf(game) then obj:Destroy() end
	end));

	Registry[obj.Model] = obj; Active[obj] = true;
	return obj;
end;

function luna_xyz_ESP:AddObjectListener(parent, options)

	assert(typeof(parent) == "Instance", ('Invalid argument #1 to "luna_xyz_ESP:AddObjectListener" (Instance expected, got %s)'):format(typeof(parent)));
	assert(typeof(options) == "table", ('Invalid argument #2 to "luna_xyz_ESP:AddObjectListener" (table expected, got %s)'):format(typeof(options)));

	local filter = options.filter;	
	assert(filter == nil or typeof(filter) == "function", ('Invalid argument "filter" to "luna_xyz_ESP:AddObjectListener" (function expected, got %s)'):format(typeof(options)));

	local scope = string.lower(tostring(options.scope or "children"));

	assert(typeof(scope) == "string", ('Invalid argument "scope" to "luna_xyz_ESP:AddObjectListener" (string expected, got %s'):format(typeof(options)));
	assert(scope == "descendants" or scope == "children", ('Invalid argument "scope" to "luna_xyz_ESP:AddObjectListener" ("children" or "descendants" expected, got %s)'):format(scope));

	local baseConfig = {};
	local __delay = tonumber(options.delay) or 0;

	for k, v in options do
		if not LISTENER_KEYS[k] then baseConfig[k] = v end;
	end;

	if baseConfig.Name == nil then baseConfig.Name = "{name}"; end;
	local listener = { Parent = parent; Scope = scope; Stopped = false; Connections = {}; };

	local function createESP(obj)

		if listener.Stopped or obj.Parent == nil then return; end;
		if not (obj:IsA("Model") or obj:IsA("BasePart")) then return; end;

		local existing = Registry[obj];
		if existing and not existing.Destroyed then return; end;

		local cloned_baseConfig = baseConfig

		if filter then

			local success, result = pcall(filter, obj);

			if not success then return debug_warn(('AddObjectListener: Filter error for "%s", error: %s'):format(obj:GetFullName(), tostring(result))); end;
			if result == false or result == nil then return; end;

			if typeof(result) == "table" then cloned_baseConfig = Methods:Merge(baseConfig, result); end;
		end;

		cloned_baseConfig = Methods:Merge(cloned_baseConfig, {}); cloned_baseConfig.Model = obj;
		local success, data = pcall(luna_xyz_ESP.Add, luna_xyz_ESP, cloned_baseConfig);
		
		if not success then return debug_warn(('AddObjectListener: Failed to register "%s", error: %s'):format(obj:GetFullName(), tostring(data))); end;
		if options.callback and typeof(options.callback) == "function" then Methods:SafeCallback(options.callback, obj, data) end; return;
	end;

	local signal = scope == "children" and parent.ChildAdded or parent.DescendantAdded;
	local objects = scope == "children" and parent:GetChildren() or parent:GetDescendants();

	table.insert(listener.Connections, signal:Connect(function(obj)

		if __delay > 0 then return task.delay(__delay, createESP, obj); end;
		return task.defer(createESP, obj);
	end));

	task.spawn(function()

		for i, obj in objects do

			if listener.Stopped then return; end;
			createESP(obj); if i % 100 == 0 then task.wait(); end;
		end;
	end);

	function listener:Destroy()

		self.Stopped = true;
		for _, c in self.Connections do pcall(function() c:Disconnect(); end); end;

		table.clear(self.Connections);
		Listeners[self] = nil;
	end

	listener.Stop = listener.Destroy;
	Listeners[listener] = true;

	return listener;
end;

function luna_xyz_ESP:Show()
	self.Visible = true;
end;

function luna_xyz_ESP:Hide()
	self.Visible = false;
end;

function luna_xyz_ESP:ToggleVisibility()
	self.Visible = not self.Visible;
end;

function luna_xyz_ESP:Get(model)
	return Registry[model];
end;

function luna_xyz_ESP:Clear()

	for v in Listeners do v:Stop(); end;
	for v in Active do v:Destroy(); end;

	if loopConnection then loopConnection:Disconnect(); loopConnection = nil; end;
	if luna_ui then pcall(function() luna_ui:Destroy(); end); luna_ui = nil; end;

	table.clear(Registry); table.clear(Active); table.clear(Listeners);
end;

loopConnection = runService.RenderStepped:Connect(function()

	for obj in Active do

		if obj.Destroyed then continue; end;
		Methods:SafeCallback(obj.BeforeRender, obj);	

		local success, err = xpcall(obj._Update, debug.traceback, obj);
		if not success then debug_warn(('Error updating component "%s", error: %s'):format(obj.Model:GetFullName(), err)); continue; end;

		Methods:SafeCallback(obj.AfterRender, obj);
	end
end);

getgenv().luna_xyz_ESP = luna_xyz_ESP;
luna_xyz_ESP.Destroy = luna_xyz_ESP.Clear;

return luna_xyz_ESP;
