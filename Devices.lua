---@diagnostic disable: undefined-global
---------------------------------------------------------------
--- Device classses (2) ------------------------------------------
--- DirigeraDevice, base class for all devices
--- Light, Lamps etc
--- LightController, Remote controller with buttons
--- Speaker, typically Sonos
--- Gateway, The hub
--- MotionSensor, usually combined with light sensor
--- LightSensor, usually combined with motion sensor
--- DoorSensor, magnetic sensor
--- AirSensor, 
--- BinaySwitch, Outlet
--- Speaker, Sonos players
---------------------------------------------------------------
DG = DG or { childs = {}}
local fmt = string.format
local function round(s) return math.floor(s+0.5) end
local devices = { id={}, type={}, deviceType={}, name={} } 
DG.devices = devices

local function dumpAttributes(id,a)
  for k,v in pairs(a or {}) do
    local d = DG.devices.id[id]
    local name = d.attributes.customName
    name = name and name ~= "" and name or "<noname>"
    v = type(v)=='table' and json.encode(v) or v
    DEBUGF('test',"%s -%s: %s",name,k,v)
  end
end

function QuickApp:defineClasses()
  
  class 'DirigeraDevice'
  function DirigeraDevice:__init(d) -- class for all devices
    self.id = d.id
    self.type = d.type
    self.deviceType = d.deviceType
    self.name = d.attributes.customName or "<noname>"
    if self.name == "" then self.name = "<noname>" end
    self.attributes = d.attributes
    local r = {}
    for _,v in ipairs(d.capabilities.canReceive or {}) do r[v] = true end
    self.canReceive = r -- can-receieve map
    self.capabilities = d.capabilities
    if self.isReachable ~= d.isReachable then
      self.isReachable = d.isReachable
      printc('yellow',"Init %s '%s' reachable: %s",self.deviceType,self.name,d.isReachable)
    end
    dumpAttributes(d.id,d.attributes)
  end
  function DirigeraDevice:change(data)
    if data.isReachable and self.isReachable ~= data.isReachable then
      self.isReachable = data.isReachable
      printc('yellow',"Change '%s' reachable: %s",self.name,data.isReachable)
    end
    dumpAttributes(data.id,data.attributes)
    if self.child then self.child:updateProperty('dead',self.isReachable==false) end
    if self.child then self:update(data) end
  end
  function DirigeraDevice:update(d) end -- Called when device is updated
  function DirigeraDevice:created() 
    if self.child then 
      local manufacturer, model = self.attributes.manufacturer or "", self.attributes.model or ""
      setTimeout(function() self.child:updateProperty('manufacturer',manufacturer) end,0)
      self.child:updateProperty('model',model)
      self.child:updateProperty('dead',self.isReachable==false)
    end
  end
  
  --- Device classes
  class 'ChildDimmableLight'(QwikAppChild) -- Light that only have dimming capabilities
  function ChildDimmableLight:__init(d) QwikAppChild.__init(self,d) end
  function ChildDimmableLight:turnOn()
    self:updateValue(100)
    self.dev:turnOn()
  end
  function ChildDimmableLight:turnOff() 
    self:updateValue(0)
    self.dev:turnOff() 
  end
  function ChildDimmableLight:setValue(level) 
    print("SETLEVEL",level)
    self.dev:setLevel(level)
    self.ignoreValue=true
  end
  function ChildDimmableLight:updateValue(level) --0..100
    if not self.ignoreValue then
      self:updateProperty('value',math.min(99,self.dev.lightLevel))
      self:updateProperty('state',level>0)
    end
    self.ignoreValue=false
  end
  class 'ChildTempLight'(ChildDimmableLight) -- Light with temp control
  function ChildTempLight:__init(d) ChildDimmableLight.__init(self,d) end
  function ChildTempLight:setTemperature(temp) --0..100
    print(json.encode(temp))
    if type(temp)=='table' then temp = temp.values[1] end
    self.dev:setTemperature(temp) 
  end 
  function ChildTempLight:updateTemperature(temp) --0..255
    DEBUGF('color',"TempLight updateTemperature called %s",temp)
    temp = round(temp/255*100)
    self:setVariable('temp',temp)
    self:updateView('temp','value',tostring(temp))
  end 
  
  class 'ChildColorLight'(ChildTempLight) -- Light with color control
  function ChildColorLight:__init(d) ChildTempLight.__init(self,d) end
  function ChildColorLight:setColor(r,g,b,w)
    local color = string.format("%d,%d,%d,%d", r or 0, g or 0, b or 0, w or 0)
    self:updateProperty("color", color)
    self.dev:setRGB(r,g,b,w) 
  end 
  function ChildColorLight:updateTemperature(temp) --0..255
    DEBUGF('color',"ColorLight updateTemp called %s",temp)
    local cc = self.properties.colorComponents 
    cc.warmWhite = temp
    self:updateProperty("colorComponents", cc)
  end
  function ChildColorLight:updateColor(r,g,b,w)
    local color = string.format("%d,%d,%d,%d", r or 0, g or 0, b or 0, w or 0)
    DEBUGF('color',"ColorLight updateColor called %s",color)
    self:updateProperty("color", color)
    local cc = self.properties.colorComponents 
    cc.red,cc.green,cc.blue,cc.white = r,g,b,cc.white and w or nil
    self:updateProperty("colorComponents", cc)
  end
  function ChildColorLight:setColorComponents(colorComponents) -- Called by HC3 UI
    DEBUGF('color',"setColorComponents called %s",json.encode(colorComponents))
    if colorComponents.warmWhite and not colorComponents.red then
      DEBUGF('color',"setColorComponents.temp")
      return self:setTemperature(colorComponents.warmWhite) -- 0..255
    end
    local cc = self.properties.colorComponents
    local isColorChanged = false
    for k,v in pairs(colorComponents) do
      if cc[k] and cc[k] ~= v then cc[k] = v isColorChanged = true end
    end
    if isColorChanged == true then
      self:updateProperty("colorComponents", cc)
      self:setColor(cc["red"], cc["green"], cc["blue"], cc["white"])
    end
  end
  
  -- Normalize a color-temperature bound to Kelvin. Some bulbs (e.g. KAJPLATS)
  -- report the bounds in mireds (153..454) while colorTemperature itself is
  -- always Kelvin; no bulb has a Kelvin bound below 1000, so the range is
  -- unambiguous. (cf. dirigera-python _bound_to_kelvin)
  local function boundToKelvin(b)
    if b and b > 0 and b < 1000 then return round(1000000 / b) end
    return b
  end

  class 'Light'(DirigeraDevice)
  function Light:__init(d)
    DirigeraDevice.__init(self,d)
    if self.canReceive.colorHue and ChildColorLight then
      DG.childs[self.id] = {
        name = self.name, 
        type = 'com.fibaro.colorController',
        className = 'ChildColorLight',
        properties = {colorComponents = {red=0,green=0,blue=0,warmWhite=0}}
      }
    elseif self.canReceive.colorTemperature and ChildTempLight then
      DG.childs[self.id] = {
        name = self.name,
        type = 'com.fibaro.multilevelSwitch',
        className = 'ChildTempLight',
        properties = {
          uiView = json.decode('[{"components":[{"name":"tempLabel","style":{"weight":"0.5"},"text":"TEMPERATURE","type":"label","visible":true},{"eventBinding":{"onChanged":[{"params":{"actionName":"UIAction","args":["onChanged","setTemperature","$event.value"]},"type":"deviceAction"}]},"max":"100","min":"0","name":"tempSlider","style":{"weight":"1.0"},"text":"","type":"slider","visible":true}],"style":{"weight":"1.0"},"type":"horizontal"}]') 
        }
      }
    elseif self.canReceive.lightLevel and ChildDimmableLight then
      DG.childs[self.id] = {
        name = self.name,
        type = 'com.fibaro.multilevelSwitch',
        className = 'ChildDimmableLight',
        properties = { uiView = {} }
      } 
    else
      ERRORF("Device %s can't recieve lightLevel, colorHue or colorTemperature",self.name)
    end
  end
  function Light:turnOn()
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {isOn = true}}})
  end
  function Light:turnOff()
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {isOn = false}}})
  end
  function Light:setLevel(level)
    if not self.canReceive.lightLevel then
      ERRORF("Device %s can't recieve lightLevel",self.name)
      return
    end
    if type(level)=='table' then level = tonumber(level.values[1]) end
    level = level or self.lightLevel
    if level > 100 then level = 100 elseif level < 1 then level = 1 end
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {lightLevel = level}}})
  end
  function Light:setRGB(r,g,b,w)
    -- w is accepted for symmetry with the HC3 colorController API but the
    -- Dirigera hub controls colour via HSV (no separate white channel for RGB
    -- bulbs); the white component is intentionally ignored here.
    if not self.canReceive.colorHue then
      ERRORF("Device %s can't recieve colorHue",self.name)
      return
    end
    local h,s,v = RGB2HSV(r,g,b)
    quickApp:DPUT(fmt("/devices/%s",self.id),
    {{attributes = {
      colorHue = h, colorSaturation = s/100,
      lightLevel = round(v),
    }}})
  end
  function Light:setTemperature(temp) --0..255 (0 = coldest, 255 = warmest)
    local tempOrg = temp
    if not self.canReceive.colorTemperature then
      ERRORF("Device %s can't recieve colorTemperature",self.name)
      return
    end
    local attrs = self.attributes
    if not (attrs.colorTemperatureMin and attrs.colorTemperatureMax) then
      ERRORF("Device %s missing colorTemperatureMin/Max",self.name)
      return
    end
    -- Bounds may be mireds on some bulbs (see boundToKelvin); work in Kelvin.
    local kMin, kMax = boundToKelvin(attrs.colorTemperatureMin), boundToKelvin(attrs.colorTemperatureMax)
    local coolest = math.max(kMin, kMax)
    local warmest = math.min(kMin, kMax)
    temp = round(coolest + (warmest - coolest)*temp/255.0)
    if temp > coolest then temp = coolest end
    if temp < warmest then temp = warmest end
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {colorTemperature = temp}}})
  end
  
  local filter = {colorMode=true,colorHue=true,colorSaturation=true,lightLevel=true,colorTemperature=true,isOn=true}
  
  function Light:update(d)
    local a,n = {},0 -- Log interesting attributes
    for k,v in pairs(d.attributes) do n=n+1; if filter[k] then a[k] = v end end
    DEBUGF("color",json.encode(a))
    self.colorMode = d.attributes.colorMode or self.colorMode
    if d.attributes.isOn ~= nil then self.isOn = d.attributes.isOn end
    self.colorSaturation = d.attributes.colorSaturation or self.colorSaturation
    self.colorHue = d.attributes.colorHue or self.colorHue
    self.lightLevel = d.attributes.lightLevel or self.lightLevel
    self.colorTemperature = d.attributes.colorTemperature or self.colorTemperature
    if self.colorMode == 'temperature' then
      if self.colorTemperature and self.child.setTemperature then
        local attrs = self.attributes
        if not (attrs.colorTemperatureMin and attrs.colorTemperatureMax) then return end
        local kMin, kMax = boundToKelvin(attrs.colorTemperatureMin), boundToKelvin(attrs.colorTemperatureMax)
        local coolest = math.max(kMin, kMax)
        local warmest = math.min(kMin, kMax)
        local k = boundToKelvin(self.colorTemperature)
        if k > coolest then k = coolest end
        if k < warmest then k = warmest end
        -- slider: 0 = coldest .. 255 = warmest
        local temp = round((coolest - k)/(coolest - warmest)*255)
        self.child:updateTemperature(temp)
      end
    elseif self.colorMode == 'color' then
      if self.colorHue and self.colorSaturation and self.lightLevel and self.child.updateColor then
        local r,g,b = HSV2RGB(self.colorHue,100*self.colorSaturation,self.lightLevel)
        self.child:updateColor(r,g,b,self.lightLevel or 0)
      end
    end
    if self.isOn then
      self.child:updateValue(self.lightLevel)
    else
      self.child:updateProperty('state',false)
      self.child:updateProperty('value',0)
      self.child.ignoreValue = false
    end
  end
  
  -- Remotes (lightController, shortcutController, soundController,
  -- blindsController): child device of type com.fibaro.remoteController.
  -- Presses arrive as 'remotePressEvent' on the websocket; they are
  -- re-published as centralSceneEvents so HC3 scenes can trigger on them.
  local function experimental(deviceType, fibaroType)
    printc("yellow","EXPERIMENTAL: IKEA %s mapped to %s - please report issues",deviceType,fibaroType)
  end
  class 'ChildRemote'(QwikAppChild)
  function ChildRemote:__init(d) QwikAppChild.__init(self,d) end
  local remoteClickMap = { singlePress='Pressed', doublePress='Pressed2', longPress='HeldDown' }
  function ChildRemote:press(clickPattern)
    local keyAttribute = remoteClickMap[clickPattern]
    if not keyAttribute then
      printc("yellow","Unknown clickPattern '%s' from %s (treated as Pressed)",clickPattern,self.name)
      keyAttribute = 'Pressed'
    end
    api.post("/plugins/publishEvent", {
      type = "centralSceneEvent",
      source = self.id,
      data = { keyId = 1, keyAttribute = keyAttribute },
    })
  end

  class 'Remote'(DirigeraDevice)
  function Remote:__init(d)
    DirigeraDevice.__init(self,d)
    experimental(d.deviceType,"com.fibaro.remoteController")
    local interfaces = nil
    if d.attributes.batteryPercentage then interfaces = {'battery'} end
    DG.childs[self.id] = {
      name = self.name,
      type = 'com.fibaro.remoteController',
      className = 'ChildRemote',
      interfaces = interfaces,
      properties = { userDescription = "EXPERIMENTAL IKEA "..d.deviceType.." support" },
    }
  end
  function Remote:created()
    DirigeraDevice.created(self)
    if self.child then
      -- The keyAttributes users can pick in scene triggers on the HC3.
      self.child:updateProperty('centralSceneSupport', {
        { keyAttributes = {"Pressed","Pressed2","HeldDown"}, keyId = 1 },
      })
    end
  end
  function Remote:press(clickPattern)
    printc("yellow","Remote press: '%s' %s",self.name,clickPattern)
    if self.child then self.child:press(clickPattern) end
  end
  function Remote:update(d)
    if d.attributes.batteryPercentage ~= nil then
      self.batteryPercentage = d.attributes.batteryPercentage
      if self.child then self.child:updateProperty('batteryLevel',self.batteryPercentage) end
    end
    if d.attributes.isOn ~= nil then
      DEBUGF('test',"Controller %s isOn: %s",self.name,d.attributes.isOn)
    end
  end

  class 'LightController'(Remote)
  -- IKEA steering remotes: Remote provides the remoteController child
  -- and press() handling.
  function LightController:__init(d)
    Remote.__init(self,d)
  end
  
  class 'ChildSpeaker'(QwikAppChild)
  function ChildSpeaker:__init(d) QwikAppChild.__init(self,d) end
  function ChildSpeaker:play() self.dev:play() end
  function ChildSpeaker:setMute(f) self.dev:setMute(f==0) end
  function ChildSpeaker:stop() self.dev:stop() end
  function ChildSpeaker:pause() self.dev:pause() end
  function ChildSpeaker:next() self.dev:next() end
  function ChildSpeaker:prev() self.dev:prev() end
  function ChildSpeaker:setVolume(vol) self.dev:setVolume(vol) end
  --playback: 'playbackPaused', // 'playbackPlaying'
  class 'Speaker'(DirigeraDevice)
  function Speaker:__init(d)
    DirigeraDevice.__init(self,d)
    DG.childs[self.id] = {
      name = self.name,
      type = 'com.fibaro.player',
      className = 'ChildSpeaker'
    }
  end
  function Speaker:play()
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {playback = "playbackPlaying"}}})
  end
  function Speaker:stop()
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {playback = "playbackPaused"}}})
  end
  function Speaker:pause()
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {playback = "playbackPaused"}}})
  end
  function Speaker:setMute(v)
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {isMuted = v}}})
  end
  function Speaker:setVolume(v)
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {volume = v}}})
  end
  function Speaker:prev()
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {playback = "playbackPrevious"}}})
  end
  function Speaker:next()
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {playback = "playbackNext"}}})
  end
  local speakerStates = {
    playbackPaused = 'paused',
    playbackPlaying = 'playing',
    playbackStopped = 'stopped',
    playbackIdle = 'stopped',
    playbackBuffering = 'buffering',
    [""] = 'unknown'
  }
  local function getIF(v,dflt) if v==nil then return dflt else return v end end
  function Speaker:update(d)
    local stat,res = pcall(function()
      local attr = d.attributes
      if attr.playbackAudio then
        self.playbackAudio = attr.playbackAudio.playItem
      end
      --self.power = geattr.power or self.power
      self.volume = getIF(attr.volume,self.volume)
      self.muted = getIF(attr.isMuted,self.muted)
      self.state = getIF(attr.playback,self.state)
      if self.child then
        local child = self.child
        child:updateProperty('volume',self.volume)
        child:updateProperty('mute',self.muted)
        child:updateProperty('state',speakerStates[self.state])
        if self.playbackAudio then
          local song = self.playbackAudio
          child:setVariable("artist",song.artist or "")
          child:setVariable("title",song.title or "")
          child:setVariable("album",song.album or "")
        end
      end
    end)
    if not stat then 
      printc("red","Speaker update error: %s",res) 
    end
  end
  
  class 'Gateway'(DirigeraDevice)
  function Gateway:__init(d)
    DirigeraDevice.__init(self,d)
  end
  
  class 'ChildMotionSensor'(QwikAppChild)
  function ChildMotionSensor:__init(d) QwikAppChild.__init(self,d) end
  
  class 'MotionSensor'(DirigeraDevice)
  function MotionSensor:__init(d)
    DirigeraDevice.__init(self,d)
    DG.childs[self.id] = {
      name = self.name,
      type = 'com.fibaro.motionSensor',
      className = 'ChildMotionSensor',
      interfaces = {'battery'}
    }
  end
  function MotionSensor:update(d)
    if d.attributes.isDetected ~= nil then self.isDetected = d.attributes.isDetected end
    if d.attributes.isOn ~= nil then self.isOn = d.attributes.isOn end
    self.batteryPercentage = d.attributes.batteryPercentage
    printc("yellow","Motion isOn:%s isDetected:%s",self.isOn,self.isDetected)
    self.child:updateProperty('value',self.isDetected)
    self.child:updateProperty('batteryLevel',self.batteryPercentage)
  end
  
  class 'ChildLightSensor'(QwikAppChild)
  function ChildLightSensor:__init(d) QwikAppChild.__init(self,d) end
  
  class 'LightSensor'(DirigeraDevice)
  function LightSensor:__init(d)
    DirigeraDevice.__init(self,d)
    if self.name == "" then
      local r = DG.childs[d.relationId.."_1"]
      if r then self.name = r.name.."(Temp)" end
    end
    DG.childs[self.id] = {
      name = self.name,
      type = 'com.fibaro.lightSensor',
      className = 'ChildLightSensor',
      interfaces = {'battery'}
    }
  end
  function LightSensor:update(d)
    self.illuminance = d.attributes.illuminance or self.illuminance
    self.batteryPercentage = d.attributes.batteryPercentage or self.batteryPercentage
    self.child:updateProperty('value',self.illuminance)
    local r = DG.devices.id[(d.relationId or "").."_1"]
    if r then 
      self.batteryPercentage = r.object.batteryPercentage
    end
    self.child:updateProperty('batteryLevel',self.batteryPercentage)
  end
  
  class 'ChildDoorSensor'(QwikAppChild)
  function ChildDoorSensor:__init(d) QwikAppChild.__init(self,d) end
  
  class 'DoorSensor'(DirigeraDevice)
  function DoorSensor:__init(d)
    DirigeraDevice.__init(self,d)
    DG.childs[self.id] ={
      name = self.name,
      type = 'com.fibaro.doorSensor',
      className = 'ChildDoorSensor',
      interfaces = {'battery'}
    }
  end
  function DoorSensor:update(d)
    if d.attributes.isOpen ~= nil then self.isOpen = d.attributes.isOpen end
    self.batteryPercentage = d.attributes.batteryPercentage or self.batteryPercentage
    self.child:updateProperty('value',self.isOpen)
    self.child:updateProperty('batteryLevel',self.batteryPercentage)
  end
  
  class 'ChildWaterSensor'(QwikAppChild)
  function ChildWaterSensor:__init(d) QwikAppChild.__init(self,d) end
  
  class 'WaterSensor'(DirigeraDevice)
  function WaterSensor:__init(d)
    DirigeraDevice.__init(self,d)
    DG.childs[self.id] ={
      name = self.name,
      type = 'com.fibaro.floodSensor',
      className = 'ChildWaterSensor',
      interfaces = {'battery'}
    }
  end
  function WaterSensor:update(d)
    if d.attributes.waterLeakDetected ~= nil then self.waterLeakDetected = d.attributes.waterLeakDetected end
    self.batteryPercentage = d.attributes.batteryPercentage or self.batteryPercentage
    self.child:updateProperty('value',self.waterLeakDetected)
    self.child:updateProperty('batteryLevel',self.batteryPercentage)
  end
  
  class 'ChildPM25Sensor'(QwikAppChild)
  function ChildPM25Sensor:__init(d) 
    QwikAppChild.__init(self,d) 
    setTimeout(function() self:updateProperty("unit"," µg/m³") end,0)
    setTimeout(function() self:updateProperty("deviceIcon",550) end,0)
  end
  class 'ChildVocSensor'(QwikAppChild)
  function ChildVocSensor:__init(d) QwikAppChild.__init(self,d) 
    setTimeout(function() self:updateProperty("unit"," ppm") end,0)
    setTimeout(function() self:updateProperty("deviceIcon",273) end,0)
  end
  class 'ChildTempSensor'(QwikAppChild)
  function ChildTempSensor:__init(d) QwikAppChild.__init(self,d) end
  class 'ChildHumiditySensor'(QwikAppChild)
  function ChildHumiditySensor:__init(d) QwikAppChild.__init(self,d) end
  
  class 'AirSensor'(DirigeraDevice)
  function AirSensor:__init(d)
    DirigeraDevice.__init(self,d)
    local manufacturer, model = d.attributes.manufacturer or "", d.attributes.model or ""
    DG.childs[self.id.."_pm25"] = {
      name = self.name.."(PM25)",
      type = 'com.fibaro.multilevelSensor',
      properties = {unit = " µg/m³", manufacturer = manufacturer, model = model},
      className = 'ChildPM25Sensor'
    }
    DG.childs[self.id.."_voc"] = {
      name = self.name.."(tVOC)",
      type = 'com.fibaro.multilevelSensor',
      properties = {unit = " ppm", manufacturer = manufacturer, model = model},
      className = 'ChildVocSensor'
    }
    DG.childs[self.id] = {
      name = self.name.."(Humidity)",
      type = 'com.fibaro.humiditySensor',
      properties = {manufacturer = manufacturer, model = model},
      className = 'ChildHumiditySensor'
    }
    DG.childs[self.id.."_temp"] = {
      name = self.name.."(Temp)",
      type = 'com.fibaro.temperatureSensor',
      
      className = 'ChildTempSensor'
    }
  end
  function AirSensor:change(data)
    if data.isReachable and self.isReachable ~= data.isReachable then
      self.isReachable = data.isReachable
      printc('yellow',"Change '%s' reachable: %s",self.name,data.isReachable)
    end
    dumpAttributes(data.id,data.attributes)
    local dead = self.isReachable == false
    for _,id in ipairs({self.id.."_pm25", self.id.."_voc", self.id, self.id.."_temp"}) do
      local c = quickApp.children[id]
      if c then c:updateProperty('dead', dead) end
    end
    self:update(data)
  end
  function AirSensor:update(d)
    self.currentRH = d.attributes.currentRH or self.currentRH
    self.currentPM25 = d.attributes.currentPM25 or self.currentPM25
    self.vocIndex = d.attributes.vocIndex or self.vocIndex
    self.currentTemperature = d.attributes.currentTemperature or self.currentTemperature
    local PM = quickApp.children[self.id.."_pm25"]
    if PM then PM:updateProperty('value',self.currentPM25) end
    local RH = quickApp.children[self.id]
    if RH then RH:updateProperty('value',self.currentRH) end
    local TEMP = quickApp.children[self.id.."_temp"]
    if TEMP then TEMP:updateProperty('value',self.currentTemperature) end
    local VOC = quickApp.children[self.id.."_voc"]
    if VOC then VOC:updateProperty('value',self.vocIndex) end
  end
  
  class 'ChildBinarySwitch'(QwikAppChild)
  function ChildBinarySwitch:__init(d)
    QwikAppChild.__init(self,d)
  end
  function ChildBinarySwitch:turnOn() self.dev:turnOn() end
  function ChildBinarySwitch:turnOff() self.dev:turnOff() end
  
  class 'BinarySwitch'(DirigeraDevice)
  function BinarySwitch:__init(d)
    DirigeraDevice.__init(self,d)
    local interfaces = {}
    -- INSPELNING reports energy on the outlet itself; GRILLPLATS instead
    -- exposes a separate electricalSensor endpoint (same relationId).
    if d.attributes.totalEnergyConsumed then 
      table.insert(interfaces,'energy') 
    end
    if d.attributes.currentActivePower then 
      table.insert(interfaces,'power') 
    end
    if #interfaces == 0 then interfaces = nil end
    DG.childs[self.id] = {
      name = self.name,
      type = 'com.fibaro.binarySwitch',
      className = 'ChildBinarySwitch',
      interfaces = interfaces
    }
  end
  function BinarySwitch:turnOn()
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {isOn = true}}}) 
  end
  function BinarySwitch:turnOff()
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {isOn = false}}})
  end
  function BinarySwitch:update(data)
    if not self.child then return end
    self.currentAmps = data.attributes.currentAmps or self.currentAmps
    self.currentVoltage = data.attributes.currentVoltage or self.currentVoltage
    self.currentActivePower = data.attributes.currentActivePower or self.currentActivePower
    self.totalEnergyConsumed = data.attributes.totalEnergyConsumed or self.totalEnergyConsumed
    if data.attributes.isOn ~= nil then self.isOn = data.attributes.isOn end
    self.child:updateProperty('value',self.isOn)
    if self.currentActivePower then
      self.child:updateProperty('power',self.currentActivePower)
    end
    if self.totalEnergyConsumed then
      self.child:updateProperty('energy',self.totalEnergyConsumed)
    end
  end
  
  ---------------------------------------------------------------
  --- EXPERIMENTAL device classes ---------------------------------
  --- Implemented from the community spec (dirigera-openapi, firmware
  --- 2.975.4) but never tested against real hardware. Mappings to
  --- Fibaro types are best guesses - feedback from the community welcome.
  ---------------------------------------------------------------

  -- Blinds: IKEA levels are 'percent closed' (0 = open), Fibaro
  -- rollerShutter uses 0 = closed .. 100 = open, so invert.
  class 'ChildBlinds'(QwikAppChild)
  function ChildBlinds:__init(d) QwikAppChild.__init(self,d) end
  function ChildBlinds:turnOn() self.dev:setValue(100) end
  function ChildBlinds:turnOff() self.dev:setValue(0) end
  function ChildBlinds:setValue(v) self.dev:setValue(v) end
  function ChildBlinds:stop() self.dev:stop() end

  class 'Blinds'(DirigeraDevice)
  function Blinds:__init(d)
    DirigeraDevice.__init(self,d)
    experimental("blinds","com.fibaro.rollerShutter")
    DG.childs[self.id] = {
      name = self.name,
      type = 'com.fibaro.rollerShutter',
      className = 'ChildBlinds',
      properties = { userDescription = "EXPERIMENTAL IKEA blinds support" },
    }
  end
  function Blinds:setValue(v)
    if type(v)=='table' then v = tonumber(v.values[1]) end
    v = math.max(0,math.min(100,tonumber(v) or 0))
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {blindsTargetLevel = 100-v}}})
  end
  function Blinds:stop()
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {blindsState = "stopped"}}})
  end
  function Blinds:update(d)
    local level = d.attributes.blindsCurrentLevel
    if level == nil then level = d.attributes.blindsTargetLevel end
    if level ~= nil and self.child then self.child:updateProperty('value',100-level) end
    if d.attributes.blindsState ~= nil then
      DEBUGF('test',"Blinds %s state: %s",self.name,d.attributes.blindsState)
    end
  end

  -- Air purifier: three children - on/off (fanMode), fan speed (motorState)
  -- and a PM2.5 sensor. Motor state 0 = off.
  class 'ChildAirPurifier'(QwikAppChild)
  function ChildAirPurifier:__init(d) QwikAppChild.__init(self,d) end
  function ChildAirPurifier:turnOn() self.dev:turnOn() end
  function ChildAirPurifier:turnOff() self.dev:turnOff() end
  class 'ChildAirPurifierFan'(QwikAppChild)
  function ChildAirPurifierFan:__init(d) QwikAppChild.__init(self,d) end
  function ChildAirPurifierFan:turnOn() self.dev:turnOn() end
  function ChildAirPurifierFan:turnOff() self.dev:turnOff() end
  function ChildAirPurifierFan:setValue(v) self.dev:setFanSpeed(v) end
  class 'ChildAirPurifierPM25'(QwikAppChild)
  function ChildAirPurifierPM25:__init(d)
    QwikAppChild.__init(self,d)
    setTimeout(function() self:updateProperty("unit"," µg/m³") end,0)
    setTimeout(function() self:updateProperty("deviceIcon",550) end,0)
  end

  class 'AirPurifier'(DirigeraDevice)
  function AirPurifier:__init(d)
    DirigeraDevice.__init(self,d)
    experimental("airPurifier","binarySwitch + multilevelSwitch + multilevelSensor")
    local manufacturer, model = d.attributes.manufacturer or "", d.attributes.model or ""
    DG.childs[self.id] = {
      name = self.name,
      type = 'com.fibaro.binarySwitch',
      className = 'ChildAirPurifier',
      properties = { userDescription = "EXPERIMENTAL IKEA airPurifier on/off", manufacturer = manufacturer, model = model },
    }
    DG.childs[self.id.."_fan"] = {
      name = self.name.."(Fan)",
      type = 'com.fibaro.multilevelSwitch',
      className = 'ChildAirPurifierFan',
      properties = { userDescription = "EXPERIMENTAL IKEA airPurifier fan speed", manufacturer = manufacturer, model = model },
    }
    DG.childs[self.id.."_pm25"] = {
      name = self.name.."(PM25)",
      type = 'com.fibaro.multilevelSensor',
      className = 'ChildAirPurifierPM25',
      properties = { manufacturer = manufacturer, model = model },
    }
  end
  function AirPurifier:change(data)
    if data.isReachable and self.isReachable ~= data.isReachable then
      self.isReachable = data.isReachable
      printc('yellow',"Change '%s' reachable: %s",self.name,data.isReachable)
    end
    local dead = self.isReachable == false
    for _,id in ipairs({self.id, self.id.."_fan", self.id.."_pm25"}) do
      local c = quickApp.children[id]
      if c then c:updateProperty('dead', dead) end
    end
    self:update(data)
  end
  function AirPurifier:turnOn()
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {fanMode = "on"}}})
  end
  function AirPurifier:turnOff()
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {fanMode = "off"}}})
  end
  function AirPurifier:setFanSpeed(v)
    if type(v)=='table' then v = tonumber(v.values[1]) end
    -- motorState: 0 = off, 1 = auto, up to 50 for manual speeds
    -- (dirigera-python validates 0..50)
    v = math.max(0,math.min(50,tonumber(v) or 0))
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {motorState = v}}})
  end
  function AirPurifier:update(d)
    local fanMode = d.attributes.fanMode or self.fanMode
    self.fanMode = fanMode
    self.motorState = d.attributes.motorState or self.motorState
    self.currentPM25 = d.attributes.currentPM25 or self.currentPM25
    local sw = quickApp.children[self.id]
    if sw and fanMode ~= nil then sw:updateProperty('value',fanMode ~= "off") end
    local fan = quickApp.children[self.id.."_fan"]
    if fan and self.motorState then fan:updateProperty('value',self.motorState) end
    local pm = quickApp.children[self.id.."_pm25"]
    if pm and self.currentPM25 then pm:updateProperty('value',self.currentPM25) end
  end

  -- Electrical sensor: a monitoring-only endpoint (e.g. the GRILLPLATS plug's
  -- energy endpoint) that reports power and energy but cannot be switched
  -- (canReceive is customName only). Found in dirigera-python; not yet in the
  -- openapi spec. Can be a multi-part endpoint of another device (id "_2"
  -- suffix + relationId) or standalone - handled identically here.
  -- Mapped Fibaro-style: one powerSensor child with the 'energy' interface,
  -- like the FGWP wall plug's energy/power interfaces; the HC3 energy panel
  -- then accumulates consumption for it.
  class 'ChildElectricalSensor'(QwikAppChild)
  function ChildElectricalSensor:__init(d)
    QwikAppChild.__init(self,d)
    setTimeout(function() self:updateProperty("unit","W") end,0)
  end

  class 'ElectricalSensor'(DirigeraDevice)
  function ElectricalSensor:__init(d)
    DirigeraDevice.__init(self,d)
    experimental("electricalSensor","com.fibaro.powerSensor + energy interface")
    local manufacturer, model = d.attributes.manufacturer or "", d.attributes.model or ""
    DG.childs[self.id] = {
      name = self.name,
      type = 'com.fibaro.powerSensor',
      className = 'ChildElectricalSensor',
      interfaces = {'energy'},
      properties = { userDescription = "EXPERIMENTAL IKEA electricalSensor power/energy", manufacturer = manufacturer, model = model },
    }
  end
  function ElectricalSensor:update(d)
    self.currentActivePower = d.attributes.currentActivePower or self.currentActivePower
    self.totalEnergyConsumed = d.attributes.totalEnergyConsumed or self.totalEnergyConsumed
    if self.child then
      if self.currentActivePower then
        self.child:updateProperty('value',self.currentActivePower)
        self.child:updateProperty('power',self.currentActivePower)
      end
      if self.totalEnergyConsumed then
        self.child:updateProperty('energy',self.totalEnergyConsumed)
      end
    end
  end

  -- Occupancy sensor: like a motion sensor but mapped to Fibaro's
  -- presenceSensor type (VALLHORN etc.).
  class 'ChildPresenceSensor'(QwikAppChild)
  function ChildPresenceSensor:__init(d) QwikAppChild.__init(self,d) end

  class 'OccupancySensor'(DirigeraDevice)
  function OccupancySensor:__init(d)
    DirigeraDevice.__init(self,d)
    experimental("occupancySensor","com.fibaro.presenceSensor")
    DG.childs[self.id] = {
      name = self.name,
      type = 'com.fibaro.presenceSensor',
      className = 'ChildPresenceSensor',
      interfaces = {'battery'},
      properties = { userDescription = "EXPERIMENTAL IKEA occupancySensor support" },
    }
  end
  function OccupancySensor:update(d)
    if d.attributes.isDetected ~= nil then self.isDetected = d.attributes.isDetected end
    self.batteryPercentage = d.attributes.batteryPercentage or self.batteryPercentage
    self.child:updateProperty('value',self.isDetected)
    self.child:updateProperty('batteryLevel',self.batteryPercentage)
  end

  -- Generic switch: a device (or one button of it) that can operate a
  -- light, speaker, blind or shortcut (controlMode). Map to a dimmer when
  -- it accepts lightLevel, otherwise a plain switch.
  class 'GenericSwitch'(DirigeraDevice)
  function GenericSwitch:__init(d)
    DirigeraDevice.__init(self,d)
    local fibaroType = self.canReceive.lightLevel and "com.fibaro.multilevelSwitch" or "com.fibaro.binarySwitch"
    experimental("genericSwitch",fibaroType)
    local desc = "EXPERIMENTAL IKEA genericSwitch (controlMode="..tostring(d.attributes.controlMode or "?")..")"
    if self.canReceive.lightLevel then
      DG.childs[self.id] = { name = self.name, type = 'com.fibaro.multilevelSwitch',
        className = 'ChildDimmableLight', properties = { userDescription = desc } }
    elseif self.canReceive.isOn then
      DG.childs[self.id] = { name = self.name, type = 'com.fibaro.binarySwitch',
        className = 'ChildBinarySwitch', properties = { userDescription = desc } }
    else
      ERRORF("genericSwitch %s: no isOn/lightLevel in canReceive - no child created",self.name)
    end
  end
  function GenericSwitch:turnOn()
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {isOn = true}}})
  end
  function GenericSwitch:turnOff()
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {isOn = false}}})
  end
  function GenericSwitch:setLevel(level)
    if type(level)=='table' then level = tonumber(level.values[1]) end
    level = math.max(1,math.min(100,tonumber(level) or 1))
    quickApp:DPUT(fmt("/devices/%s",self.id),{{attributes = {lightLevel = level}}})
  end
  function GenericSwitch:update(d)
    if not self.child then return end
    if d.attributes.isOn ~= nil then self.isOn = d.attributes.isOn end
    self.lightLevel = d.attributes.lightLevel or self.lightLevel
    if self.canReceive.lightLevel then
      self.child:updateValue(self.isOn and self.lightLevel or 0)
    else
      self.child:updateProperty('value',self.isOn)
    end
  end

  -- Repeater: network infrastructure, tracked for reachability only.
  -- No Fibaro type fits; no child device is created.
  class 'Repeater'(DirigeraDevice)
  function Repeater:__init(d)
    DirigeraDevice.__init(self,d)
  end

  ---------------
  local function NoDevice(d)
    print("Device not implemented: ",d.deviceType)
    print(json.encode(d))
  end
  local deviceTypeMap = {
    ["light"] = Light,
    ["lightController"] = LightController,
    ["speaker"] = Speaker,
    ["gateway"] = Gateway,
    ["motionSensor"] = MotionSensor,
    ["lightSensor"] = LightSensor,
    ["openCloseSensor"] = DoorSensor,
    ["environmentSensor"] = AirSensor,
    ["outlet"] = BinarySwitch,
    ["blinds"] = Blinds,                        -- EXPERIMENTAL
    ["waterSensor"] = WaterSensor,
    ["airPurifier"] = AirPurifier,              -- EXPERIMENTAL
    ["occupancySensor"] = OccupancySensor,      -- EXPERIMENTAL
    ["genericSwitch"] = GenericSwitch,          -- EXPERIMENTAL
    ["shortcutController"] = Remote,            -- EXPERIMENTAL
    ["soundController"] = Remote,               -- EXPERIMENTAL
    ["blindsController"] = Remote,              -- EXPERIMENTAL
    ["repeater"] = Repeater,
    ["electricalSensor"] = ElectricalSensor,    -- EXPERIMENTAL
  }
  
  function DG:addDevice(d)
    devices.id[d.id] = d
    devices.type[d.type] = d
    devices.deviceType[d.deviceType] = d
    if d.attributes.customName and d.attributes.customName ~= "" then
      devices.name[d.attributes.customName] = d
    end
    d.object = (deviceTypeMap[d.deviceType] or NoDevice)(d)
  end
  
  local scenes = {}
  function DG:addScene(d)
    scenes[d.info.name] = d
  end
  
  function QuickApp:scene(name,trigger)
    local scene = scenes[name]
    if not scene then ERRORF("Scene %s not found",name) return end
    if trigger == false then
      self:DPOST(fmt("/scenes/%s/undo",scene.id))
    else
      self:DPOST(fmt("/scenes/%s/trigger",scene.id))
    end
  end
  
  function QuickApp:createScene(name,icon,sceneType,triggers,actions)
    ---Creates a new scene.
    --- Note:
    ---To create an empty scene leave actions and triggers None.
    -- Args:
    --     info (Info): Name & Icon
    --     type (SceneType): typically USER_SCENE
    --     triggers (List[Trigger]): Triggers for the Scene (An app trigger will be created automatically)
    --     actions (List[Action]): Actions that will be run on Trigger
    
    -- Returns:
    --     Scene: Returns the newly created scene.
    local triggerList = json.util.InitArray({})
    if triggers then
      for _,x in ipairs(triggers) do triggerList[#triggerList+1] = json.encode(x) end
      
    end
    local actionList = json.util.InitArray({})
    if actions then
      for _,x in ipairs(actions) do actionList[#actionList+1] = json.encode(x) end
    end
    local data = {
      info = {name=name,icon=icon or "scenes_snowflake"},
      type =  sceneType or "userScene",
      triggers = triggerList,
      actions = actionList,
    }
    local d = json.encode(data)
    self:DPOST("/scenes/",data,function(d)
      print(json.encode(d))
    end)
  end
  
  function DG:linkDevices() 
    for _,d in pairs(devices.id) do
      local child = quickApp.children[d.id]
      if child then 
        d.object.child = child
        child.dev = d.object
        d.object:update(d)
        d.object:created()
      end
    end
  end
  
end