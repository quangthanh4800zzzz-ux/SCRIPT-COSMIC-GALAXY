--[[
  KEEL COMBO  |  Blox Fruits
  Auto Farm + Auto Attack + MAP OPTIMIZER

  GOM 3 PHAN DOC LAP, BAT/TAT RIENG:
   1) MAP OPTIMIZER  (moi lan load, don sach map -> giam CPU/RAM/VRAM)
      - Xoa Decal / Texture / SurfaceAppearance       -> het texture streaming
      - Xoa ParticleEmitter / Beam / Trail / Fire / Smoke / Sparkles
      - Xoa PointLight / SpotLight / SurfaceLight     -> het shadow render
      - Xoa PostEffect (Blur/Bloom/DOF/SunRays/ColorCorrection) + Clouds
      - Tat Sky box, Atmosphere density/haze/glare
      - Ep BasePart: CastShadow=false, Material=SmoothPlastic, Reflectance=0
      - MeshPart: xoa TextureID, ha chi tiet
      - StrongOptimize: xoa Union/CSG, Bone, Accessory (KHONG dung Motor6D/Constraint)
      - FreezePhysics: DA TAT MAC DINH. Ban cu anchor moi part tinh roi ep
        CanCollide=true -> part trang tri thanh dac ngay tai cho nguoi dung dung
        => ket cung, khong di chuyen duoc. AllowSleep=true moi la cach dung.
      - Lighting: GlobalShadows=false, Technology=Compatibility, khong specular
      - Terrain: Decoration=false, WaterWaveSize=0, WaterTransparency=1
      - Sound: xoa sound trang tri
      - settings().Rendering.QualityLevel = Level01 (thap nhat)
      - MeshPartDetailLevel = Level01, EagerBulkExecution = true
      - StreamingTargetRadius clamp 256..384

   2) AUTO ATTACK  — gop tu autoatacck.luau
      - FastCore: RegisterAttack + RegisterHit qua Modules/Net
      - HacNoCu: RegisterHit qua RemoteEvent co attribute "Id" (cloneref, XOR encode)
      - CombatPass: CombatUtil:ApplyDamageHighlight + CameraShaker:Stop
      - Rate mac dinh 2e-9, range 60 studs

   3) AUTO FARM  — Keel goc
    1. Doc level
    2. Bay toi NPC roi StartQuest
    3. Doc so quai can giet
    4. Truoc khi farm: lay moc spawn MOT LAN roi khoa
    5. Quai spawn trong 4 studs cua diem do -> tag con do
    6. Smart bring: ghim dung yen, khong chen, clamp SpawnBringRadius
    7. CHI bring khi da cach TAM CUM <= BringStartDist (40 studs).
       Dang bay: KHONG bring
    8. GOM CUM: cac moc spawn duoc gom thanh tung CUM, moi cum 1 TAM.
       Tam cum cach moi moc trong cum toi da ClusterMaxRadius (200 studs).
       To hop 2/3/4 moc duoc may tu thu het, lay ket qua phu nhieu moc nhat
       voi ban kinh nho nhat. Moi moc chi thuoc DUNG 1 cum; moc le -> cum
       rieng, nen PHU HET moc spawn.
    9. Bay THANG toi tam cum (1 dich duy nhat), roi bring quai cua DUNG cac
       moc thuoc cum do ve tam. Xong cum moi di cum khac.
   10. Doi cum khi: bi ket (khong giet duoc con nao trong StallSeconds),
       hoac cum da het quai va da dung o tam du lau (ClusterDwell).
       Cum CHUNG (>= 2 moc) luon lam TRUOC; cum LE (1 moc nam xa moi cum khac)
       chi farm SAU KHI khong cum chung nao con quai.
   11. Khong con moc nao: fallback quai gan nhat (neu bat FallbackAny),
       khong thi cho spawn.
   12. Auto Haki Vu Trang (Buso) + auto doi trang bi khi farm.
   13. KHOA CUNG quai (K.BringSnap / K.BringAnchor / K.BringFreezeAI):
       - snap thang vao dich, KHONG keo muot (het canh quai "bay" qua)
       - neo HumanoidRootPart (Anchored) -> khong luc nao keo di duoc
       - tat AI: WalkSpeed/JumpPower/JumpHeight = 0, PlatformStand = true,
         EvaluateStateMachine = false, tat het HumanoidStateType
       - xoa moi BodyVelocity/BodyPosition/AlignPosition/LinearVelocity...
         va zero AssemblyLinearVelocity/AssemblyAngularVelocity MOI FRAME
   14. Load script xong farm OFF: phai bam ON moi chay.

  Da BO (cac co che chong len nhau lam bring bi keo tum lum):
   - hop moc lien tuc (hopMode/hopIdx/padEnteredAt)
   - sweep / no-damage (sweepMode/sweepIdx/NoDamageSweep/NoDamageSeconds)
   - hang doi quai co san cho lan farm dau (preQueue/preCaptured/PreFarmTimeout)
   - be lai / doi muc tieu giua duong (takeFresh + 3 cho reroute SwitchEmptyDist)
   - pickSpawnSmart / padIsReady / padHasLive

  Fix (ban nay):
   - Khong require GuideModule / GuideData / DialoguesList o top-level nua.
     Chi giu INSTANCE + require lazy trong task.spawn => het "Unknown require".
   - tagged[] khoa bang Instance, moi cho doc deu qua tagOf() co guard
     => het "Key 'slot' not found in table ...".
   - applyPins tu clear pin khi phase khac approach/hold => khong bao gio
     keo quai luc dang bay.

  Paste vao executor. Settings o panel ben PHAI man hinh.
  Tat nhanh: getgenv().Keel.Enabled = false
]]

getgenv().Keel = getgenv().Keel or {}
local CFG = getgenv().Keel

CFG.Enabled        = false
CFG.Optimize       = true
CFG.AutoAttack     = true
CFG.StrongOptimize = true
CFG.OptimizeInterval   = 6
-- So giay dau sau khi nap: LAP LAI CAU HINH toan cuc (RE) moi 0.5s, de bat kip
-- Lighting / chat luong render bi game ghi de khi respawn hoac doi khu.
-- KHONG phai "quet map moi 0.5s": quet map la viec DAT, xem SweepRampGap.
CFG.BoostRamp          = 20
-- Gian cach TOI THIEU giua 2 lan QUET MAP (giay). Mot luot quet = mot lan
-- `Workspace:GetDescendants()` tren toan map + mot luot quet Sound. Chay no moi
-- 0.5s la tu bop CPU chu khong phai boost FPS — do dung la loi da lam nguoi dung
-- dung im khong di chuyen duoc.
CFG.SweepRampGap       = 8    -- trong luc ramp: toi da ~2-3 luot
CFG.SweepMinGap        = 30   -- sau ramp: toi da 2 luot / phut
CFG.KeepEnemyVisuals   = false
-- DA TAT: xem ghi chu o `sweepWorld` (buoc 3). Anchor + ep CanCollide lam ket
-- nguoi choi. Giu khoa lai de ai bat cung biet minh dang lam gi.
CFG.FreezePhysics      = false
CFG.KillTerrainDeco    = true
CFG.StripSounds        = true
CFG.GuiKeepKeywords    = { "Keel", "keel" }
CFG.AttackRate     = 0.000000002
CFG.AttackRange    = 60

if getgenv().KeelUnhook then
    pcall(getgenv().KeelUnhook)
end

local K = getgenv().Keel or {}
getgenv().Keel = K
K.Enabled = false         -- LOAD SCRIPT XONG FARM OFF: phai bam ON moi chay
K.TweenSpeed = 320       -- studs / giay
K.BringDistance = 280    -- chi keo quai trong tam nay (so voi ban)
K.FarmYOffset = 20       -- dung cao hon SPAWN, khong theo Y quai
K.BringSmooth = 0.22      -- chi dung khi BringSnap = false
K.SpawnTagRadius = 4     -- tag quai moi spawn gan diem spawn
K.SpawnBringRadius = 200  -- khong keo quai ra ngoai tam nay tu spawn cua no
K.StallSeconds = 14       -- khong giet duoc con nao trong bay nhieu giay thi doi cum
K.SkipBoss = true
K.FallbackAny = true

-- ==== KHOA CUNG QUAI (bring cung 100%) ====
-- Quai bi ghim: khong AI, khong vector, khong luc day -> dung yen tai cho.
K.BringSnap = true        -- true = dat thang vao dich (khong Lerp, het canh "bay")
K.BringAnchor = true      -- true = neo HumanoidRootPart: khong luc nao keo di duoc
K.BringFreezeAI = true    -- true = tat state machine + moi HumanoidStateType

-- ==== CUM MOC SPAWN (cluster) ====
-- Thay cho co che cu (hop moc / sweep / hang doi pre-farm / be lai giua duong):
-- gom cac moc spawn thanh tung CUM, moi cum co 1 TAM chung. Bay toi tam roi
-- bring quai tu dung cac moc thuoc cum do ve tam. Khong con bay qua bay lai.
K.UseClusters = true      -- bat gom cum (tat = moi moc 1 cum rieng, nhu cu)
K.ClusterMinPads = 4      -- can it nhat 4 moc moi gom cum that su
K.ClusterMaxRadius = 200  -- tam cum cach moi moc trong cum toi da 200 studs
K.ClusterMaxSize = 4      -- so moc toi da thu trong 1 to hop (2..4)
K.ClusterDwell = 0        -- KHONG cho: doi cum ngay khi het quai trong 80 studs
K.SpawnRescan = 15        -- giay: quet lai moc spawn de noi them moc moi
-- KHONG cho sau khi giet. Truoc day = 1 (giet xong phai doi 1 giay moi doi cum),
-- nhung nguoi dung yeu cau bo han do tre. Dat 0 = doi ngay khi het quai.
-- Van giu bien nay de bat lai duoc neu thay doi cum qua nhanh.
-- Cua chan 140 studs (SwitchMinDist) VAN con nguyen: chi doi khi sach quai trong 140.
K.SwitchDelay = 0
K.ReleaseLoose = true     -- tha quai KHONG con la muc tieu: tra vi tri + AI 100%

-- ==== BAN KINH KIEM TRA TRUOC KHI DOI CUM / DIEM SPAWN ====
-- 3 muc, dung cho 3 viec khac nhau:
K.SwitchCheckDist = 80    -- sau moi kill: khong con quai trong 80 studs -> XET doi cum
K.SwitchMinDist = 140     -- CUA CHAN CUNG: CHI duoc doi khi KHONG con quai trong 140 studs
K.SoloAfterDist = 40      -- cum LE chi duoc farm khi moi cum CHUNG deu sach trong 40 studs

K.BringStartDist = 40     -- CHI bring khi con cach tam cum <= 40 studs

-- ==== AUTO HAKI / AUTO EQUIP ====
K.AutoHaki = true         -- tu bat Haki Vu Trang (Buso) khi dang farm
K.AutoEquip = "none"      -- "none" | "melee" | "fruit" | "sword" | "gun"

-- ==== AURA ATTACK (bang settings rieng, xem panel "Aura") ====
-- 3 duong danh doc lap, bat/tat rieng tung duong. Aura chay khi K.Enabled va
-- K.AutoAttack (da set o tren). K.AuraOnlyFarm = true => CHI danh dung loai quai
-- dang farm, khong dung toi player khac trong Workspace.Characters.
K.AuraTick = 0.016        -- giay giua 2 nhip duong 1 (FastCore)
K.AuraFast = true         -- duong 1: Modules/Net  RE/RegisterAttack + RE/RegisterHit
K.AuraHac = true          -- duong 2: RemoteEvent co attribute "Id" (HacNoCu)
K.AuraCombat = true       -- duong 3: CombatUtil + ApplyDamageHighlight
K.AuraOnlyFarm = false    -- false = danh CA NGUOI CHOI LAN QUAI; true = chi quai dang farm
K.FarmEnemy = ""          -- loai quai dang farm — farm loop tu set moi vong

-- ==== QUET TONG DIEM SPAWN (nut "Quet spawn" trong bang Settings) ====
-- Map khong co `_WorldOrigin/EnemySpawns` thi moc spawn phai SUY tu vi tri quai
-- dang song: muon thay HET moc thi moi moc phai co 1 con dang dung o do.
-- => Giet het quai (danh le, KHONG bring de chung chet ngay tai moc), cho spawn
--    lai, roi gom lai toan bo moc spawn.
K.ScanRun = false         -- bam nut -> bat len; farm loop chay quy trinh quet
K.ScanWait = 10           -- giay cho quai spawn lai sau khi da giet het
K.ScanStuck = 30          -- giay: so quai khong giam them -> bo pha "danh le"

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer

local function waitChild(parent, name, t)
    return parent:WaitForChild(name, t or 12)
end

local Data = waitChild(LP, "Data")
local Level = waitChild(Data, "Level")
local Remotes = waitChild(ReplicatedStorage, "Remotes")
local CommF_ = waitChild(Remotes, "CommF_")

-- Quests: GIU INSTANCE, khong require o top-level (cung loi "Unknown require"
-- nhu GuideModule/GuideData/DialoguesList). Resolve lazy qua safeRequire ben duoi.
local QuestsInst = ReplicatedStorage:FindFirstChild("Quests")
local Quests = nil

-- Module handles.
-- QUAN TRONG: trong mot so executor / LSP context, `require(instance)` nem
-- "Unknown require: ... GuideModule.luau" va loi nay VAN NOI LEN top-level
-- du da boc pcall (no xay ra luc resolve, khong phai luc goi).
-- => Khong bao gio require o top-level. Chi giu INSTANCE, require lazy
--    trong task.spawn + pcall, va co co "da thu" de khong spam.
local GuideModInst = ReplicatedStorage:FindFirstChild("GuideModule")
local GuideDataChild = nil
local DLInst = ReplicatedStorage:FindFirstChild("DialoguesList")

pcall(function()
    if not GuideModInst then
        GuideModInst = ReplicatedStorage:WaitForChild("GuideModule", 8)
    end
    if GuideModInst then
        GuideDataChild = GuideModInst:FindFirstChild("GuideData")
            or GuideModInst:WaitForChild("GuideData", 6)
    end
    if not DLInst then
        DLInst = ReplicatedStorage:FindFirstChild("DialoguesList")
    end
end)

local _guideMod, _guideModTried = nil, false
local _guideData, _guideDataTried = nil, false
local _dl, _dlTried = nil, false

-- require trong task.spawn: neu executor nem loi resolve, no chi giet thread
-- nay, khong lam chet script chinh.
local function safeRequire(inst, slot)
    if typeof(inst) ~= "Instance" then
        return
    end
    task.spawn(function()
        local ok, mod = pcall(require, inst)
        if ok and mod ~= nil then
            slot(mod)
        end
    end)
end

-- require co the yield -> lan goi dau co the tra nil. KHONG danh dau "tried"
-- vinh vien: chi bo qua khi da co ket qua, hoac khi instance khong ton tai.
local function getQuests()
    if typeof(Quests) == "table" then
        return Quests
    end
    if typeof(QuestsInst) ~= "Instance" then
        QuestsInst = ReplicatedStorage:FindFirstChild("Quests")
            or ReplicatedStorage:WaitForChild("Quests", 5)
    end
    if typeof(QuestsInst) ~= "Instance" then
        return nil
    end
    safeRequire(QuestsInst, function(mod)
        Quests = mod
    end)
    return nil
end

local function getGuideMod()
    if _guideMod then
        return _guideMod
    end
    if typeof(GuideModInst) ~= "Instance" then
        return nil
    end
    safeRequire(GuideModInst, function(mod)
        _guideMod = mod
    end)
    return _guideMod
end

local function getGuideData()
    if _guideData then
        return _guideData
    end
    -- uu tien instance con; neu khong co thi lay tu module cha
    local target = GuideDataChild
    if typeof(target) ~= "Instance" then
        local gm = getGuideMod()
        if typeof(gm) == "table" then
            target = gm.Data or gm.GuideData
        end
    end
    if typeof(target) == "table" then
        _guideData = target
        return _guideData
    end
    if typeof(target) == "Instance" then
        safeRequire(target, function(mod)
            _guideData = mod
        end)
    end
    return _guideData
end

local function getDialogues()
    if _dl then
        return _dl
    end
    if typeof(DLInst) ~= "Instance" then
        return nil
    end
    safeRequire(DLInst, function(mod)
        _dl = mod
    end)
    return _dl
end

pcall(function()
    sethiddenproperty(LP, "SimulationRadius", 1e9)
    sethiddenproperty(LP, "MaxSimulationRadius", 1e9)
end)

local conns = {}
local function bind(sig, fn)
    local c = sig:Connect(fn)
    table.insert(conns, c)
    return c
end

----------------------------------------------------------------
-- helpers
----------------------------------------------------------------
local function root()
    local char = LP.Character
    if not char then
        return nil
    end
    return char:FindFirstChild("HumanoidRootPart")
end

local function humanoid()
    local char = LP.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function alive()
    local h = humanoid()
    local r = root()
    return h and r and h.Health > 0
end

----------------------------------------------------------------
-- AUTO HAKI VU TRANG (Buso) + AUTO EQUIP
----------------------------------------------------------------
-- Gom tat ca vao 1 bang `AH` de khong vuot gioi han 200 local cua Lua.
--
-- HAKI: game chi co MOT verb bat/tat, khong tham so:
--     CommF_:InvokeServer("Buso")   -> lat trang thai haki vu trang
-- Vi la toggle, goi lien tuc = spam remote -> phai doc trang thai
-- truoc khi goi, va co cooldown + backoff khi that bai.
-- Trang thai that: tag "Buso" tren Character, hoac child "HasBuso".
--
-- EQUIP: phan loai trang bi THAT cua game nam o thuoc tinh Tool.ToolTip:
--     "Melee" | "Sword" | "Gun" | "Fish" | "JobTool" | "Wear"
-- Trai Blox Fruit KHONG thuoc nhom tren. Ten tool fruit co dang
-- "Ten-Ten" (vd "Rocket-Rocket", "Dragon (East)-Dragon (East)",
-- "Fiend (Yeti)-Fiend (Yeti)") va co the kem attribute
-- "IsAprilFoolsFruit". Dung ca 3 dau hieu de nhan dien.
local AH = {}
AH.WANTS = { "none", "melee", "fruit", "sword", "gun" }
-- Vi "Buso" la TOGGLE, so lan lat phai LE thi haki moi BAT. Cach chac chan nhat
-- — va cung la cach moi script Blox Fruits pho bien dung — la: LAT roi DOC LAI
-- trang thai, lap lai cho toi khi thay "HasBuso". KHONG BAO GIO "bo cuoc".
--
-- BAN CU dung han sau 3 lan lat (~2 giay ke tu luc load). Chi can game chua san
-- sang trong 2 giay do (nhan vat chua load xong, remote chua tao, hoac lan goi
-- dau bi game tu choi) la haki TAT VINH VIEN cho ca phien — dung hien tuong
-- "auto haki khong hoat dong". Ngoai ra bo dem con tang NGAY CA KHI lenh gui
-- that bai, nen 3 lan loi la het luot.
AH.TOGGLE_GAP = 0.6       -- giay giua 2 lan lat lien tiep (chong spam remote)
AH.BACKOFF_GAP = 5.0      -- sau nhieu lan lien tiep khong an: LUI nhip, khong bo
AH.FAST_TRIES = 12        -- so lan lat nhanh lien tiep truoc khi lui nhip
AH.lastToggleAt = 0
AH.fastTries = 0
AH.sawOn = false          -- da tung thay haki BAT trong mang song nay (chi de hien thi)
AH.equipLastAt = 0
AH.EQUIP_RETRY = 0.75

-- (Da xoa `AH.hasTag` cung voi viec bo dau hieu tag: no khong con duoc dung de
-- quyet dinh bat/tat haki nua, xem `AH.hakiActive`.)

-- Lay remote dieu khien ky nang.
--
-- BUG CU: `CommF_` duoc lay MOT LAN luc load bang `WaitForChild(..., 12)`. Neu
-- game chua kip tao `Remotes.CommF_` trong 12 giay do thi no tra nil, va vi moi
-- loi deu bi `pcall` an di nen haki IM LANG khong bao gio bat — dung hien tuong
-- "auto haki khong hoat dong". Nay lay lai moi lan goi (2 phep FindFirstChild,
-- khong dang ke so voi nhip 0.2s).
function AH.commF()
    local r = ReplicatedStorage:FindFirstChild("Remotes")
    local c = r and r:FindFirstChild("CommF_")
    if c then
        return c
    end
    -- Duong du phong: mot so ban game dat CommF_ thang trong ReplicatedStorage.
    local direct = ReplicatedStorage:FindFirstChild("CommF_")
    if direct then
        return direct
    end
    return nil
end

-- Trang thai Haki dang bat hay khong.
--
-- CHI dung `HasBuso`. Day la dau hieu DUY NHAT duoc kiem chung boi cac script
-- Blox Fruits pho bien: game tao mot child ten "HasBuso" trong Character khi
-- haki BAT, va xoa di khi haki TAT.
--
-- BAN CU OR them attribute "Buso" cua Character/Player va tag "Buso". Rat nguy:
-- neu game dat attribute/tag do theo nghia "DA MO KHOA" (chu khong phai "dang
-- bat") thi ham nay LUON tra true -> `autoHaki` tuong haki da bat, khoa lai, va
-- KHONG BAO GIO bat haki nua. Dung y nguyen hien tuong "auto haki khong hoat dong".
function AH.hakiActive()
    local char = LP.Character
    if not char then
        return false
    end
    return char:FindFirstChild("HasBuso") ~= nil
end

-- Cac dau hieu phu — CHI de hien thi chan doan cho nguoi dung, KHONG dung de
-- quyet dinh bat/tat (xem ly do o tren).
function AH.hakiDiag()
    local char = LP.Character
    if not char then
        return "chua co nhan vat"
    end
    local bits = { "HasBuso=" .. tostring(char:FindFirstChild("HasBuso") ~= nil) }
    local okA, v = pcall(function()
        return char:GetAttribute("Buso")
    end)
    bits[#bits + 1] = "char.Buso=" .. tostring(okA and v or nil)
    local okP, pv = pcall(function()
        return LP:GetAttribute("Buso")
    end)
    bits[#bits + 1] = "plr.Buso=" .. tostring(okP and pv or nil)
    return table.concat(bits, "   ")
end

function AH.autoHaki()
    if not K.AutoHaki then
        return
    end
    if not alive() then
        return
    end

    -- Da bat roi: khong goi them. Neu haki bi TAT giua mang song (nguoi dung tu
    -- tat, game reset) thi "HasBuso" mat di va vong lap tu bat lai — khong con
    -- trang thai "khoa vinh vien" nhu ban cu.
    if AH.hakiActive() then
        AH.sawOn = true
        AH.fastTries = 0
        return
    end

    local now = tick()
    -- LUI NHIP chu khong bo cuoc: 12 lan dau cach nhau 0.6s, sau do 5 giay mot lan.
    local gap = AH.TOGGLE_GAP
    if AH.fastTries >= AH.FAST_TRIES then
        gap = AH.BACKOFF_GAP
    end
    if now - AH.lastToggleAt < gap then
        return
    end

    local remote = AH.commF()
    if not remote then
        return                 -- remote chua san sang: KHONG tinh la mot lan thu
    end

    AH.lastToggleAt = now
    -- Chi tinh la mot lan thu khi lenh THUC SU gui duoc. Ban cu tang bo dem
    -- TRUOC pcall, nen 3 lan loi (game chua nhan) la het luot -> tat vinh vien.
    local ok = pcall(function()
        remote:InvokeServer("Buso")
    end)
    if ok then
        AH.fastTries += 1
    end
end

-- Nut thu cong: bat NGAY, khong phu thuoc cong tac Auto Haki va khong bi khoang
-- nghi chan. Dung khi nguoi dung muon bat bang tay hoac de kiem tra remote.
function AH.forceHaki()
    AH.fastTries = 0
    AH.lastToggleAt = 0
    local remote = AH.commF()
    if not remote then
        return false
    end
    local ok = pcall(function()
        remote:InvokeServer("Buso")
    end)
    if ok then
        AH.lastToggleAt = tick()
    end
    return ok
end

function AH.rearmHaki()
    AH.fastTries = 0
    AH.lastToggleAt = 0
    AH.autoHaki()
end

function AH.toolTipOf(tool)
    local ok, v = pcall(function()
        return tool.ToolTip
    end)
    if ok and typeof(v) == "string" then
        return v
    end
    return nil
end

function AH.isFruitTool(tool)
    if not tool or not tool:IsA("Tool") then
        return false
    end
    if tool:GetAttribute("IsAprilFoolsFruit") == true then
        return true
    end
    local a, b = tool.Name:match("^(.-)%-(.+)$")
    return a ~= nil and a == b
end

function AH.toolCategory(tool)
    if not tool or not tool:IsA("Tool") then
        return nil
    end
    local tt = AH.toolTipOf(tool)
    if tt == "Melee" then
        return "melee"
    elseif tt == "Sword" then
        return "sword"
    elseif tt == "Gun" then
        return "gun"
    elseif tt == "Fish" or tt == "JobTool" or tt == "Wear" then
        return "other"
    end
    if AH.isFruitTool(tool) then
        return "fruit"
    end
    return "other"
end

-- Tim tool theo loai trong Backpack + Character (uu tien Backpack).
function AH.findTool(want)
    local char = LP.Character
    local back = LP:FindFirstChild("Backpack")
    local sources = {}
    if back then
        table.insert(sources, back)
    end
    if char then
        table.insert(sources, char)
    end
    for _, src in ipairs(sources) do
        for _, tool in ipairs(src:GetChildren()) do
            if tool:IsA("Tool") and AH.toolCategory(tool) == want then
                return tool
            end
        end
    end
    return nil
end

function AH.equippedCategory()
    local char = LP.Character
    if not char then
        return nil
    end
    local held = char:FindFirstChildWhichIsA("Tool")
    if not held then
        return nil
    end
    return AH.toolCategory(held)
end

function AH.autoEquip()
    local want = K.AutoEquip
    if not want or want == "none" then
        return
    end
    local hum = humanoid()
    if not hum or hum.Health <= 0 then
        return
    end
    if AH.equippedCategory() == want then
        return
    end
    local now = tick()
    if now - AH.equipLastAt < AH.EQUIP_RETRY then
        return
    end
    local tool = AH.findTool(want)
    if not tool then
        return
    end
    AH.equipLastAt = now
    pcall(function()
        hum:EquipTool(tool)
    end)
end

local function teamName()
    local t = LP.Team
    if t then
        return t.Name
    end
    local v = Data:FindFirstChild("Team") or Data:FindFirstChild("Faction")
    if v then
        return tostring(v.Value)
    end
    return "Pirates"
end

local noclipParts = {}
local noclipOn = false
local function setNoclip(on)
    noclipOn = on
    local char = LP.Character
    if not char then
        return
    end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            if on then
                if noclipParts[p] == nil then
                    noclipParts[p] = p.CanCollide
                end
                p.CanCollide = false
            elseif noclipParts[p] ~= nil then
                p.CanCollide = noclipParts[p]
            end
        end
    end
    if not on then
        table.clear(noclipParts)
    end
end

bind(RunService.Stepped, function()
    if not noclipOn then
        return
    end
    local char = LP.Character
    if not char then
        return
    end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            p.CanCollide = false
        end
    end
end)

-- Y khoa theo spawn. Khong bao gio neo theo Y live cua quai (tranh bay len troi)
local farmLockY = nil
local farmAnchor = nil -- Vector3 XZ+Y spawn
local tweenToken = 0

-- travel | approach | hold | idle
-- bring CHI khi approach/hold — khong bring luc dang bay.
local farmPhase = "idle"
local lastKillAt = tick()
local committed = nil -- { pos, lockY, name }
local knownMobs = {}
local healthWatch = {}
local bringJob = nil
local pinDest = {}
local lastPulled = 0

-- ==== CUM MOC SPAWN ====
-- clusters[i] = { center = Vector3, pads = { index moc... }, maxDist = so }
-- clusterAllow = tap index moc cua cum dang farm (bring CHI keo quai thuoc cum nay)
local clusters = {}
local clusterSig = ""        -- chu ky moc spawn -> biet khi nao phai gom lai
local clusterIdx = 0         -- cum dang farm
local clusterLocked = false  -- dang cam cum -> khong doi de khong bay qua bay lai
local clusterEnteredAt = 0   -- tick() luc toi tam cum
local clusterRadius = 0      -- ban kinh that cua cum dang farm
local clusterAllow = {}      -- [index moc] = true

local function stopBring()
    bringJob = nil
    table.clear(pinDest)
    lastPulled = 0
end

local function setPhase(p)
    if p ~= "approach" and p ~= "hold" then
        stopBring()
    end
    farmPhase = p
end

-- CHI bring khi da cach diem spawn quai gan nhat <= BringStartDist (mac dinh 40 studs).
local function approachRadius()
    return math.max(K.BringStartDist or 40, 1)
end

local function farmGoal(xz: Vector3, lockY: number)
    return Vector3.new(xz.X, lockY + K.FarmYOffset, xz.Z)
end

local function tweenTo(goal: Vector3, stopDist: number?)
    stopDist = stopDist or 5
    if not alive() then
        return false
    end
    tweenToken += 1
    local my = tweenToken
    farmLockY = nil
    farmAnchor = nil
    setPhase("travel")
    setNoclip(true)
    local h0 = humanoid()
    if h0 then
        h0:ChangeState(Enum.HumanoidStateType.Flying)
        h0.AutoRotate = false
    end
    while K.Enabled and my == tweenToken and alive() do
        local hrp = root()
        if not hrp then
            break
        end
        local delta = goal - hrp.Position
        local dist = delta.Magnitude
        if dist <= stopDist then
            hrp.CFrame = CFrame.new(goal)
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            break
        end
        local dt = RunService.Heartbeat:Wait()
        local step = math.max(K.TweenSpeed, 40) * dt
        if step >= dist then
            hrp.CFrame = CFrame.new(goal)
        else
            hrp.CFrame = CFrame.new(hrp.Position + delta.Unit * step)
        end
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end
    local h1 = humanoid()
    if h1 then
        h1.AutoRotate = true
    end
    return alive() and my == tweenToken
end

local function holdAt(goal: Vector3, lockY: number)
    local hrp = root()
    if not hrp then
        return
    end
    setNoclip(true)
    farmLockY = lockY
    farmAnchor = Vector3.new(goal.X, lockY, goal.Z)
    local pinned = Vector3.new(goal.X, lockY + K.FarmYOffset, goal.Z)
    hrp.CFrame = CFrame.new(pinned)
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    local h = humanoid()
    if h then
        h.AutoRotate = false
        h.PlatformStand = true
        pcall(function()
            h:ChangeState(Enum.HumanoidStateType.Physics)
        end)
    end
end

local function releaseHold()
    farmLockY = nil
    farmAnchor = nil
    local h = humanoid()
    if h then
        h.PlatformStand = false
        h.AutoRotate = true
    end
end

bind(RunService.Heartbeat, function()
    if not K.Enabled or farmLockY == nil or farmAnchor == nil then
        return
    end
    if not alive() then
        return
    end
    local hrp = root()
    if not hrp then
        return
    end
    local want = Vector3.new(farmAnchor.X, farmLockY + K.FarmYOffset, farmAnchor.Z)
    local p = hrp.Position
    local xz = Vector3.new(p.X - want.X, 0, p.Z - want.Z).Magnitude
    if xz < 22 then
        hrp.CFrame = CFrame.new(want)
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end
end)

----------------------------------------------------------------
-- quest resolve  (live ReplicatedStorage.Quests)
----------------------------------------------------------------
local SKIP_QUEST = {
    BartiloQuest = true,
    CitizenQuest = true,
}

local function taskInfo(entry)
    if typeof(entry) ~= "table" or typeof(entry.Task) ~= "table" then
        return nil, 0, false
    end
    local enemy, need
    for name, n in pairs(entry.Task) do
        if typeof(n) == "number" then
            enemy, need = name, n
            break
        elseif typeof(n) == "table" and typeof(n.Amount) == "number" then
            enemy, need = name, n.Amount
            break
        end
    end
    if not enemy then
        return nil, 0, false
    end
    return enemy, need, need == 1
end

local function resolveQuest()
    if typeof(Quests) ~= "table" then
        getQuests()   -- kich hoat lazy resolve, lan sau se co
    end
    if typeof(Quests) ~= "table" then
        return nil
    end
    local lv = Level.Value
    local team = teamName()
    local best
    for qName, list in pairs(Quests) do
        if not SKIP_QUEST[qName] and typeof(list) == "table" then
            for index, entry in pairs(list) do
                if typeof(entry) == "table" and typeof(entry.LevelReq) == "number" and typeof(index) == "number" then
                    if entry.MeetsRequirements == nil and entry.LevelReq <= lv then
                        local enemy, need, isBoss = taskInfo(entry)
                        if enemy and need < 50 then
                            local skip = K.SkipBoss and isBoss
                            if not skip then
                                if qName == "BanditQuest1" and team == "Marines" then
                                    -- pirate starter
                                elseif qName == "MarineQuest" and team ~= "Marines" then
                                    -- marine starter
                                else
                                    if not best or entry.LevelReq > best.level or (entry.LevelReq == best.level and index > best.index) then
                                        best = {
                                            name = qName,
                                            index = index,
                                            level = entry.LevelReq,
                                            title = entry.Name,
                                            enemy = enemy,
                                            need = need,
                                            boss = isBoss,
                                        }
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

----------------------------------------------------------------
-- live quest progress  (GuideModule.GuideData.QuestData)
----------------------------------------------------------------
local function currentQuest()
    local gd = getGuideData()
    local pack = gd and gd.Data and gd.Data.QuestData
    if typeof(pack) ~= "table" then
        return nil
    end
    local info = pack.Info or pack
    local task = info.Task
    local progress = pack.Progress or {}
    local enemy, need = nil, 0
    if typeof(task) == "table" then
        for name, n in pairs(task) do
            local amt = typeof(n) == "number" and n or (typeof(n) == "table" and n.Amount)
            if typeof(amt) == "number" then
                enemy, need = name, amt
                break
            end
        end
    end
    local have = 0
    if enemy then
        local p = progress[enemy]
        if p == true then
            have = need
        elseif typeof(p) == "number" then
            have = p
        end
    end
    return {
        internal = pack.InternalQuestName or info.InternalQuestName,
        title = info.Name or pack.Name,
        enemy = enemy,
        need = need,
        have = have,
        done = need > 0 and have >= need,
        raw = pack,
    }
end

----------------------------------------------------------------
-- NPC / enemy discovery  (no hardcoded CFrame)
----------------------------------------------------------------
local function partPos(inst)
    if not inst then
        return nil
    end
    if inst:IsA("BasePart") then
        return inst.Position
    end
    if inst:IsA("Model") then
        if inst.PrimaryPart then
            return inst.PrimaryPart.Position
        end
        local hrp = inst:FindFirstChild("HumanoidRootPart") or inst:FindFirstChild("Head")
        if hrp then
            return hrp.Position
        end
        local ok, cf = pcall(function()
            return inst:GetPivot()
        end)
        if ok and cf then
            return cf.Position
        end
    end
    return nil
end

local function searchNamed(folder, name)
    if not folder then
        return nil
    end
    local direct = folder:FindFirstChild(name)
    if direct then
        return direct
    end
    for _, c in ipairs(folder:GetChildren()) do
        if c.Name == name or string.find(c.Name, name, 1, true) then
            return c
        end
    end
    return nil
end

local function findNPC(questName: string)
    local gm = getGuideMod()
    local npcList = gm and gm.Data and gm.Data.NPCList
    if typeof(npcList) == "table" then
        for inst, info in pairs(npcList) do
            if typeof(info) == "table" and info.InternalQuestName == questName then
                local pos = info.Position
                local live = searchNamed(workspace:FindFirstChild("NPCs"), info.NPCName)
                    or (typeof(inst) == "Instance" and inst)
                local livePos = partPos(live)
                if livePos then
                    return live, livePos, info.NPCName
                end
                if typeof(pos) == "Vector3" then
                    return live, pos, info.NPCName
                end
            end
        end
    end

    local npcHint
    local DL = getDialogues()
    if typeof(DL) == "table" then
        local d = DL[questName]
        if typeof(d) == "table" then
            npcHint = d.Title or d._title or d.NPCName
        elseif typeof(d) == "string" then
            npcHint = d
        end
    end

    local folders = {
        workspace:FindFirstChild("NPCs"),
        ReplicatedStorage:FindFirstChild("NPCs"),
    }
    if npcHint then
        for _, folder in ipairs(folders) do
            local inst = searchNamed(folder, npcHint)
            local pos = partPos(inst)
            if pos then
                return inst, pos, npcHint
            end
        end
    end

    return nil, nil, npcHint
end

local function enemyFolder()
    return workspace:FindFirstChild("Enemies") or workspace:FindFirstChild("Enemy")
end

local function isLiveEnemy(model, name)
    if not model or not model:IsA("Model") then
        return false
    end
    if name and model.Name ~= name then
        return false
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    local hrp = model:FindFirstChild("HumanoidRootPart")
    if not hum or not hrp then
        return false
    end
    if hum.Health <= 0 then
        return false
    end
    if model:GetAttribute("IsBoss") and K.SkipBoss then
        if name == nil then
            return false
        end
    end
    return true
end

-- ==== ANH CHUP QUAI SONG (snapshot theo khung hinh) ====
-- `liveNear` bi goi 10-20 lan MOI frame: moi cum mot lan trong `sharedBusy` va
-- `pickClusterIndex`, cong `near80` / `near140` / `clusterLive` / `watchKills`.
-- Moi lan goi truoc day chay `GetChildren()` (cap phat bang moi) roi
-- `FindFirstChildOfClass` + `FindFirstChild` + `GetAttribute` cho TUNG con, va
-- `partPos` lai `FindFirstChild("HumanoidRootPart")` LAN NUA — tuc 4 phep tra
-- cuu instance cho moi con, cho moi lan goi, chi de tra loi cung mot cau hoi.
--
-- Nay: quet MOT lan cho moi khung hinh, giu lai luon `HumanoidRootPart` va vi
-- tri da tinh san. `SNAP.seq` tang o dau moi vong lap dieu khien (va sau khi
-- `bringAround` doi cho quai); khac so la quet lai. Khong dung dong ho nen
-- khong bao gio tra ve du lieu cu qua mot frame.
local SNAP = { seq = 0, cachedSeq = -1, name = nil, rows = nil }

local function invalidateSnapshot()
    SNAP.seq += 1
end

-- rows[i] = { model, hrp, pos }
local function liveRows(enemyName)
    if SNAP.cachedSeq == SNAP.seq and SNAP.name == enemyName then
        return SNAP.rows
    end
    local rows = {}
    local folder = enemyFolder()
    if folder then
        for _, m in ipairs(folder:GetChildren()) do
            if isLiveEnemy(m, enemyName) then
                local hrp = m:FindFirstChild("HumanoidRootPart")
                if hrp then
                    rows[#rows + 1] = { model = m, hrp = hrp, pos = hrp.Position }
                end
            end
        end
    end
    SNAP.cachedSeq = SNAP.seq
    SNAP.name = enemyName
    SNAP.rows = rows
    return rows
end

local function listEnemies(name)
    local rows = liveRows(name)
    local out = {}
    for i = 1, #rows do
        out[i] = rows[i].model
    end
    return out
end

local function nearestEnemy(name, fromPos)
    local best, bestD2
    local rows = liveRows(name)
    for i = 1, #rows do
        local p = rows[i].pos
        local dx = p.X - fromPos.X
        local dy = p.Y - fromPos.Y
        local dz = p.Z - fromPos.Z
        local d2 = dx * dx + dy * dy + dz * dz
        if not bestD2 or d2 < bestD2 then
            best, bestD2 = rows[i].model, d2
        end
    end
    -- So sanh bang BINH PHUONG (khong sqrt trong vong lap), chi sqrt MOT lan o
    -- cuoi de tra ve dung khoang cach that cho noi goi.
    return best, bestD2 and math.sqrt(bestD2) or nil
end

-- Dem so quai CUNG LOAI dang song trong ban kinh `radius` quanh `pos`.
-- Day la ham quyet dinh cho MOI viec doi cum / doi diem spawn:
--   <= 80 studs : sau moi kill, het quai gan -> xet doi cum
--   <= 140 studs: CUA CHAN CUNG — con quai thi KHONG duoc doi
--   <= 40 studs : cum CHUNG phai sach moi duoc di farm cum LE
local function liveNear(enemyName, pos, radius)
    if not pos then
        return 0
    end
    local r2 = radius * radius
    local n = 0
    local rows = liveRows(enemyName)
    for i = 1, #rows do
        local p = rows[i].pos
        local dx = p.X - pos.X
        local dy = p.Y - pos.Y
        local dz = p.Z - pos.Z
        if (dx * dx + dy * dy + dz * dz) <= r2 then
            n = n + 1
        end
    end
    return n
end

-- Co cum CHUNG (>= 2 moc) nao con quai trong ban kinh `r` quanh tam cua no?
-- Dung cho luat: cum LE chi duoc farm khi cac cum chung da SACH.
local function sharedBusy(enemyName, r)
    for _, cl in ipairs(clusters) do
        if #cl.pads >= 2 and liveNear(enemyName, cl.center, r) > 0 then
            return true
        end
    end
    return false
end

local function nearestAnyEnemy(fromPos)
    local folder = enemyFolder()
    if not folder then
        return nil
    end
    local best, bestD
    for _, m in ipairs(folder:GetChildren()) do
        if isLiveEnemy(m, m.Name) then
            if not (K.SkipBoss and m:GetAttribute("IsBoss")) then
                local p = partPos(m)
                if p then
                    local d = (p - fromPos).Magnitude
                    if not bestD or d < bestD then
                        best, bestD = m, d
                    end
                end
            end
        end
    end
    return best, bestD
end

----------------------------------------------------------------
-- spawn book + tagging
----------------------------------------------------------------
local spawnBook = {} -- [enemyName] = { {pos=Vector3}, ... }
local spawnLocked = {} -- [enemyName] = true  -- moc khong doi sau lan quet dau
local tagged = {} -- [model: Instance] = { spawn=Vector3, name=string, slot=number }
local markFolder = nil
local markedName = nil
local nextSlot = 0

local function spawnNameMatches(partName, enemyName)
    if partName == enemyName then
        return true
    end
    local prefix = enemyName .. " ["
    if string.sub(partName, 1, #prefix) == prefix then
        return true
    end
    return false
end

-- tagged CHI duoc key bang Instance. Neu mot key khong phai Instance (vd model
-- bi destroy va key thanh table/khac) thi tra ve nil ngay, khong bao gio doc
-- t.slot tren mot record tran -> tranh "Key 'slot' not found".
local function tagOf(model)
    if typeof(model) ~= "Instance" then
        return nil
    end
    local t = tagged[model]
    if typeof(t) == "table" and t.spawn ~= nil then
        return t
    end
    return nil
end

local function ensureMarkFolder()
    if markFolder and markFolder.Parent then
        return markFolder
    end
    local old = workspace:FindFirstChild("KeelSpawnMarks")
    if old then
        old:Destroy()
    end
    markFolder = Instance.new("Folder")
    markFolder.Name = "KeelSpawnMarks"
    markFolder.Parent = workspace
    return markFolder
end

local function clearMarks()
    if markFolder then
        markFolder:Destroy()
        markFolder = nil
    end
    markedName = nil
end

local function paintSpawnMarks(enemyName)
    ensureMarkFolder()
    markFolder:ClearAllChildren()
    markedName = enemyName
    local list = spawnBook[enemyName] or {}
    for i, s in ipairs(list) do
        local p = Instance.new("Part")
        p.Name = "Spawn_" .. i
        p.Anchored = true
        p.CanCollide = false
        p.CanQuery = false
        p.CanTouch = false
        p.CastShadow = false
        p.Material = Enum.Material.Neon
        p.Color = Color3.fromRGB(126, 162, 182)
        p.Transparency = 0.45
        p.Size = Vector3.new(4, 0.35, 4)
        p.CFrame = CFrame.new(s.pos)
        p.Parent = markFolder

        local ring = Instance.new("Part")
        ring.Name = "Ring_" .. i
        ring.Anchored = true
        ring.CanCollide = false
        ring.CanQuery = false
        ring.CanTouch = false
        ring.CastShadow = false
        ring.Shape = Enum.PartType.Cylinder
        ring.Material = Enum.Material.ForceField
        ring.Color = Color3.fromRGB(236, 232, 225)
        ring.Transparency = 0.55
        ring.Size = Vector3.new(0.2, K.SpawnTagRadius * 2, K.SpawnTagRadius * 2)
        ring.CFrame = CFrame.new(s.pos) * CFrame.Angles(0, 0, math.rad(90))
        ring.Parent = markFolder

        local bb = Instance.new("BillboardGui")
        bb.Size = UDim2.fromOffset(120, 28)
        bb.StudsOffset = Vector3.new(0, 3, 0)
        bb.AlwaysOnTop = true
        bb.Parent = p
        local lab = Instance.new("TextLabel")
        lab.BackgroundTransparency = 1
        lab.Size = UDim2.fromScale(1, 1)
        lab.Font = Enum.Font.GothamMedium
        lab.TextSize = 12
        lab.TextColor3 = Color3.fromRGB(236, 232, 225)
        lab.Text = enemyName .. "  #" .. i
        lab.Parent = bb
    end
end

-- To sang cac moc thuoc cum dang farm (allow = { [index] = true }).
local function highlightPads(allow)
    if not markFolder then
        return
    end
    for _, ch in ipairs(markFolder:GetChildren()) do
        if ch:IsA("BasePart") and string.sub(ch.Name, 1, 6) == "Spawn_" then
            local n = tonumber(string.sub(ch.Name, 7))
            if n and allow[n] then
                ch.Color = Color3.fromRGB(236, 232, 225)
                ch.Transparency = 0.18
            else
                ch.Color = Color3.fromRGB(126, 162, 182)
                ch.Transparency = 0.45
            end
        end
    end
end

local function uniquePush(list, pos)
    for _, s in ipairs(list) do
        if (s.pos - pos).Magnitude < 6 then
            return false
        end
    end
    table.insert(list, { pos = pos })
    return true
end

local function scanWorldSpawns(enemyName)
    local list = {}
    local origin = workspace:FindFirstChild("_WorldOrigin")
    local spawns = origin and origin:FindFirstChild("EnemySpawns")
    if spawns then
        for _, p in ipairs(spawns:GetChildren()) do
            if p:IsA("BasePart") or p:IsA("Model") then
                if spawnNameMatches(p.Name, enemyName) then
                    local pos = partPos(p)
                    if pos then
                        uniquePush(list, pos)
                    end
                end
            end
        end
    end
    if #list == 0 then
        local regions = origin and origin:FindFirstChild("EnemyRegions")
        if regions then
            local inst = searchNamed(regions, enemyName)
            local pos = partPos(inst)
            if pos then
                uniquePush(list, pos)
            end
        end
    end
    return list
end

-- Lay moc mot lan roi KHOA. Khu vuc spawn khong doi — khong quet lai, khong ghi de.
local function ensureSpawns(enemyName)
    if spawnLocked[enemyName] and spawnBook[enemyName] and #spawnBook[enemyName] > 0 then
        if markedName ~= enemyName or markFolder == nil or not markFolder.Parent then
            paintSpawnMarks(enemyName)
        end
        return spawnBook[enemyName]
    end
    local list = scanWorldSpawns(enemyName)
    if #list > 0 then
        spawnBook[enemyName] = list
        spawnLocked[enemyName] = true
        paintSpawnMarks(enemyName)
    else
        spawnBook[enemyName] = spawnBook[enemyName] or {}
    end
    return spawnBook[enemyName]
end

-- Map stream dan: lan quet dau co the chua thay het moc spawn. Quet lai dinh ky
-- va NOI THEM moc moi vao CUOI danh sach. Chi so moc cu KHONG doi, nen cum dang
-- farm khong bi xao tron — chi khi co moc moi thi `ensureClusters` tu gom lai
-- (chu ky moc spawn doi) va so dem moc duoc cap nhat lai.
local spawnScanAt = 0
local function refreshSpawns(enemyName)
    local book = spawnBook[enemyName]
    if not book then
        return false
    end
    if tick() < spawnScanAt then
        return false
    end
    spawnScanAt = tick() + math.max(K.SpawnRescan or 15, 5)
    local added = 0
    for _, s in ipairs(scanWorldSpawns(enemyName)) do
        local dup = false
        for _, old in ipairs(book) do
            if (old.pos - s.pos).Magnitude < 4 then
                dup = true
                break
            end
        end
        if not dup then
            book[#book + 1] = { pos = s.pos }
            added = added + 1
        end
    end
    if added > 0 then
        paintSpawnMarks(enemyName)
    end
    return added > 0
end

local function gcTags()
    for m in pairs(tagged) do
        if typeof(m) ~= "Instance" or m.Parent == nil then
            tagged[m] = nil
        end
    end
end

local function markMob(model, home, enemyName)
    -- Chan cung: chi tag Instance con song. Khong bao gio tao record roi.
    if typeof(model) ~= "Instance" or model.Parent == nil then
        return nil
    end
    local rec = tagged[model]
    if typeof(rec) ~= "table" then
        rec = { spawn = home, name = enemyName }
        tagged[model] = rec
    end
    rec.spawn = home
    rec.name = enemyName
    -- Luu gia tri AI GOC ngay luc ghim (quai con o moc, chua bi freezeAt sua).
    -- `releaseMob` dung lai de tra ve dung so cua server thay vi hard-code 16/50.
    if rec.walk == nil then
        local hum0 = model:FindFirstChildOfClass("Humanoid")
        if hum0 then
            rec.walk = hum0.WalkSpeed
            rec.jump = hum0.JumpPower
            rec.jumpH = hum0.JumpHeight
        end
    end
    if not rec.slot then
        nextSlot += 1
        rec.slot = nextSlot
    end
    pcall(function()
        model:SetAttribute("KeelTagged", true)
        model:SetAttribute("KeelHomeY", home.Y)
    end)
    if not model:FindFirstChild("KeelTag") then
        local hl = Instance.new("Highlight")
        hl.Name = "KeelTag"
        hl.FillColor = Color3.fromRGB(126, 162, 182)
        hl.FillTransparency = 0.78
        hl.OutlineColor = Color3.fromRGB(236, 232, 225)
        hl.OutlineTransparency = 0.3
        hl.DepthMode = Enum.HighlightDepthMode.Occluded
        hl.Parent = model
    end
    return rec
end

local function tagNearSpawns(enemyName)
    local list = spawnBook[enemyName]
    if not list or #list == 0 then
        return 0
    end
    gcTags()
    local tagR = math.max(K.SpawnTagRadius, 1)

    -- Moi moc chi nen la "home" cua MOT con. Neu nhieu con cung bi gan vao mot
    -- moc thi bring se keo chung ve cung mot diem -> chung chong len nhau.
    local claimed = {}   -- [index moc] = true
    local n = 0
    for _, m in ipairs(listEnemies(enemyName)) do
        local rec = tagOf(m)
        if rec and rec.name == enemyName then
            n += 1
            if rec.spawn then
                for i, s in ipairs(list) do
                    if (s.pos - rec.spawn).Magnitude < 0.5 then
                        claimed[i] = true
                        break
                    end
                end
            end
        end
    end

    for _, m in ipairs(listEnemies(enemyName)) do
        local rec = tagOf(m)
        if not (rec and rec.name == enemyName) then
            local p = partPos(m)
            if p then
                local bestI, bestD
                local fbI, fbD
                for i, s in ipairs(list) do
                    local d = (p - s.pos).Magnitude
                    if d <= tagR then
                        if not claimed[i] then
                            if not bestD or d < bestD then
                                bestI, bestD = i, d
                            end
                        elseif not fbD or d < fbD then
                            fbI, fbD = i, d
                        end
                    end
                end
                local pickI = bestI or fbI
                if pickI then
                    claimed[pickI] = true
                    markMob(m, list[pickI].pos, enemyName)
                    n += 1
                end
            end
        end
    end
    return n
end

local function homeOf(model, enemyName)
    local t = tagOf(model)
    if t and t.spawn then
        return t.spawn
    end
    local list = spawnBook[enemyName]
    local p = partPos(model)
    if list and p then
        local best, bestD
        for _, s in ipairs(list) do
            local d = (p - s.pos).Magnitude
            if not bestD or d < bestD then
                best, bestD = s, d
            end
        end
        if best then
            return best.pos
        end
    end
    if p then
        return p
    end
    return nil
end

local function pickFarmSpawn(enemyName, fromPos)
    local list = spawnBook[enemyName]
    if not list or #list == 0 then
        return nil
    end
    local best, bestScore
    for _, s in ipairs(list) do
        local live = 0
        for m, t in pairs(tagged) do
            if typeof(m) == "Instance" and typeof(t) == "table" and t.name == enemyName and t.spawn then
                if m.Parent and isLiveEnemy(m, enemyName) then
                    if (t.spawn - s.pos).Magnitude < 8 then
                        live += 1
                    end
                end
            end
        end
        local d = fromPos and (s.pos - fromPos).Magnitude or 0
        local score = live * 20000 - d
        if not bestScore or score > bestScore then
            best, bestScore = s, score
        end
    end
    return best
end

local function spawnIndexOf(enemyName, pos)
    local list = spawnBook[enemyName] or {}
    local bestI, bestD
    for i, s in ipairs(list) do
        local d = (s.pos - pos).Magnitude
        if not bestD or d < bestD then
            bestI, bestD = i, d
        end
    end
    return bestI or 0
end

----------------------------------------------------------------
-- GOM MOC SPAWN THANH CUM
----------------------------------------------------------------
-- Muc tieu: chia TOAN BO moc spawn thanh cac cum roi nhau, moi cum co 1 TAM
-- ma MOI moc trong cum cach tam <= K.ClusterMaxRadius (mac dinh 200 studs).
--
-- Cach lam:
--   1) Sinh ung vien tam tu MOI to hop 2..K.ClusterMaxSize moc:
--        - 2 moc  -> trung diem   ("1 duong ke")
--        - 3+ moc -> trong tam    ("tam giac / tu giac / ...")
--      Bo moi ung vien co moc cach tam > ban kinh.
--   2) Voi moi ung vien, tinh tap moc no phu duoc (<= ban kinh).
--   3) Greedy: luon chon ung vien phu duoc NHIEU moc CHUA phu nhat.
--      => moi moc chi thuoc DUNG 1 cum, khong moc nao bi dung chung.
--   4) Moc nao khong vao duoc cum nao -> cum rieng => PHU HET moc spawn.
--
-- May tu thu het cac to hop 2/3/4 roi lay ket qua tot nhat (phu nhieu nhat,
-- roi tới ban kinh nho nhat). n>24 giam con to hop 3, n>40 giam con 2.

local function clusterCombos(n, k, start, chosen, out)
    if #chosen == k then
        local copy = {}
        for i = 1, k do
            copy[i] = chosen[i]
        end
        out[#out + 1] = copy
        return
    end
    local need = k - #chosen
    for i = start, n - need + 1 do
        chosen[#chosen + 1] = i
        clusterCombos(n, k, i + 1, chosen, out)
        chosen[#chosen] = nil
    end
end

local function buildClusterCandidates(list, radius, maxK)
    local n = #list
    local cands = {}
    for k = 2, math.min(maxK, n) do
        local combos = {}
        clusterCombos(n, k, 1, {}, combos)
        for _, c in ipairs(combos) do
            local sum = Vector3.zero
            for _, i in ipairs(c) do
                sum = sum + list[i].pos
            end
            local center = sum / #c
            local worst = 0
            for _, i in ipairs(c) do
                local d = (list[i].pos - center).Magnitude
                if d > worst then
                    worst = d
                end
            end
            if worst <= radius then
                local cover = {}
                for i, s in ipairs(list) do
                    if (s.pos - center).Magnitude <= radius then
                        cover[#cover + 1] = i
                    end
                end
                if #cover >= 2 then
                    cands[#cands + 1] = { center = center, worst = worst, cover = cover }
                end
            end
        end
    end
    return cands
end

local function buildClusters(enemyName)
    local list = spawnBook[enemyName] or {}
    local radius = math.max(K.ClusterMaxRadius or 200, 30)
    local out = {}

    local minPads = math.max(K.ClusterMinPads or 4, 2)
    if not K.UseClusters or #list < minPads then
        -- Khong du moc -> moi moc 1 cum rieng (giu hanh vi cu).
        for i, s in ipairs(list) do
            out[#out + 1] = { center = s.pos, pads = { i }, maxDist = 0 }
        end
        return out
    end

    local maxK = math.clamp(K.ClusterMaxSize or 4, 2, 5)
    if #list > 24 then
        maxK = math.min(maxK, 3)
    end
    if #list > 40 then
        maxK = 2
    end

    local cands = buildClusterCandidates(list, radius, maxK)
    table.sort(cands, function(a, b)
        if #a.cover ~= #b.cover then
            return #a.cover > #b.cover
        end
        return a.worst < b.worst
    end)

    local taken = {}
    local left = #list
    for _, c in ipairs(cands) do
        if left <= 0 then
            break
        end
        local fresh = {}
        for _, i in ipairs(c.cover) do
            if not taken[i] then
                fresh[#fresh + 1] = i
            end
        end
        if #fresh >= 2 then
            local center, worst = c.center, 0
            for _, i in ipairs(fresh) do
                local d = (list[i].pos - center).Magnitude
                if d > worst then
                    worst = d
                end
            end
            -- Thu tot hon: trong tam cua DUNG nhung moc duoc phu.
            if #fresh > 2 then
                local sum = Vector3.zero
                for _, i in ipairs(fresh) do
                    sum = sum + list[i].pos
                end
                local c2 = sum / #fresh
                local w2 = 0
                for _, i in ipairs(fresh) do
                    local d = (list[i].pos - c2).Magnitude
                    if d > w2 then
                        w2 = d
                    end
                end
                if w2 <= radius and w2 < worst then
                    center, worst = c2, w2
                end
            end
            if worst <= radius then
                for _, i in ipairs(fresh) do
                    taken[i] = true
                end
                left = left - #fresh
                out[#out + 1] = { center = center, pads = fresh, maxDist = worst }
            end
        end
    end

    -- Moc le -> cum rieng. Bao dam PHU HET moc spawn.
    for i = 1, #list do
        if not taken[i] then
            out[#out + 1] = { center = list[i].pos, pads = { i }, maxDist = 0 }
        end
    end

    -- Cum lon truoc cho de nhin; chi so van on dinh vi moc spawn khong doi.
    table.sort(out, function(a, b)
        if #a.pads ~= #b.pads then
            return #a.pads > #b.pads
        end
        return a.maxDist < b.maxDist
    end)
    return out
end

local function clusterSignature(enemyName)
    local list = spawnBook[enemyName] or {}
    local parts = { enemyName, tostring(#list) }
    for i, s in ipairs(list) do
        parts[#parts + 1] = string.format("%d|%.0f,%.0f,%.0f", i, s.pos.X, s.pos.Y, s.pos.Z)
    end
    return table.concat(parts, ";")
end

-- Tra ve true neu vua gom lai (moc spawn doi / doi loai quai).
local function ensureClusters(enemyName)
    -- FALLBACK QUAN TRONG: map khong co `_WorldOrigin/EnemySpawns` (hoac chua
    -- stream xong) thi `spawnBook` rong -> khong co moc nao -> khong bao gio
    -- farm duoc. Luc do SUY MOC SPAWN TU VI TRI QUAI DANG SONG: quai dung o
    -- dau thi moc spawn o do. Chi lam khi moc spawn CHUA duoc khoa, de khi
    -- `_WorldOrigin` xuat hien thi lan quet that lai thay the.
    local book = spawnBook[enemyName]
    if (not book or #book == 0) and not spawnLocked[enemyName] then
        local seed = book or {}
        for _, m in ipairs(listEnemies(enemyName)) do
            local home = homeOf(m, enemyName) or partPos(m)
            if home then
                local dup = false
                for _, old in ipairs(seed) do
                    if (old.pos - home).Magnitude < 4 then
                        dup = true
                        break
                    end
                end
                if not dup then
                    seed[#seed + 1] = { pos = home }
                end
            end
        end
        if #seed > 0 then
            spawnBook[enemyName] = seed
            paintSpawnMarks(enemyName)
            book = seed
        end
    end

    local sig = clusterSignature(enemyName)
    if sig == clusterSig and #clusters > 0 then
        return false
    end
    -- GIU NGUYEN cum dang farm neu moc spawn moi khong lam cum do doi.
    -- Neu khong, mot lan quet lai giua chung (K.SpawnRescan) se lam mat cum ->
    -- nha chon cum lai tu dau -> bay di trong khi quai con trong 140 studs,
    -- tuc la vi pham cua chan 140 cua nguoi dung.
    local keepPads, keepN
    if clusterLocked and clusterIdx >= 1 and clusters[clusterIdx] then
        keepN = #clusters[clusterIdx].pads
        keepPads = {}
        for _, pi in ipairs(clusters[clusterIdx].pads) do
            keepPads[pi] = true
        end
    end
    clusterSig = sig
    clusters = buildClusters(enemyName)
    clusterIdx = 0
    clusterLocked = false
    clusterEnteredAt = 0
    clusterRadius = 0
    clusterAllow = {}
    if keepPads then
        for i, cl in ipairs(clusters) do
            if #cl.pads == keepN then
                local same = true
                for _, pi in ipairs(cl.pads) do
                    if not keepPads[pi] then
                        same = false
                        break
                    end
                end
                if same then
                    -- (khong goi setCluster duoc: no khai bao SAU ham nay)
                    clusterIdx = i
                    clusterLocked = true
                    clusterEnteredAt = 0
                    clusterRadius = cl.maxDist
                    clusterAllow = {}
                    for _, pi in ipairs(cl.pads) do
                        clusterAllow[pi] = true
                    end
                    highlightPads(clusterAllow)
                    break
                end
            end
        end
    end
    return true
end

-- So quai dang song ma "nha" cua no nam trong cum nay.
local function clusterLive(cl, enemyName)
    local n = 0
    for _, m in ipairs(listEnemies(enemyName)) do
        local home = homeOf(m, enemyName)
        if home then
            local idx = spawnIndexOf(enemyName, home)
            for _, pi in ipairs(cl.pads) do
                if pi == idx then
                    n = n + 1
                    break
                end
            end
        end
    end
    return n
end

-- Chon cum. `clusters` da duoc sort san: cum NHIEU moc truoc, cum LE (1 moc)
-- sau cung. Thu tu uu tien:
--   1) cum CHUNG (>= 2 moc) co quai trong K.SoloAfterDist (40 studs) quanh tam
--   2) cum LE co quai trong 40 studs — CHI khi MOI cum CHUNG deu SACH trong
--      K.SoloAfterDist. Dung luat nguoi dung: cac diem spawn da lien ket voi
--      nhau ma het quai trong 40 studs thi moi bay toi farm diem le.
--   3) di vong theo thu tu mang (cum chung truoc => farm le SAU CUNG)
--
-- CA 3 TANG DUNG CHUNG MOT BAN KINH (K.SoloAfterDist). Neu tang 1 dem quai o
-- MOI khoang cach (vd clusterLive) thi chi can 1 cum chung con 1 con mac ket o
-- 190 studs la cum LE se KHONG BAO GIO duoc farm -> hong dung tinh nang farm le.
local function pickClusterIndex(enemyName, fromPos)
    if #clusters == 0 then
        return 0, 0
    end
    local soloR = K.SoloAfterDist or 40
    local busy = sharedBusy(enemyName, soloR)
    local bestI, bestLive, bestD
    local soloI, soloLive, soloD
    for i, cl in ipairs(clusters) do
        local live = liveNear(enemyName, cl.center, soloR)
        if live > 0 then
            local d = fromPos and (cl.center - fromPos).Magnitude or 0
            if #cl.pads <= 1 then
                -- Cum le: chi xet khi khong cum CHUNG nao con quai trong 40 studs.
                if not busy then
                    if not soloLive or live > soloLive or (live == soloLive and d < soloD) then
                        soloI, soloLive, soloD = i, live, d
                    end
                end
            elseif not bestLive or live > bestLive or (live == bestLive and d < bestD) then
                bestI, bestLive, bestD = i, live, d
            end
        end
    end
    if bestI then
        return bestI, bestLive
    end
    if soloI then
        return soloI, soloLive
    end
    return (clusterIdx % #clusters) + 1, 0
end

-- Ap cum `i` lam cum dang farm (set clusterAllow + ban kinh bring).
local function setCluster(i, enemyName)
    local cl = clusters[i]
    if not cl then
        return nil
    end
    clusterIdx = i
    clusterLocked = true
    clusterEnteredAt = 0
    clusterRadius = cl.maxDist
    clusterAllow = {}
    for _, pi in ipairs(cl.pads) do
        clusterAllow[pi] = true
    end
    highlightPads(clusterAllow)
    return cl
end

-- Doi sang cum ke tiep. Uu tien cum DANG CO QUAI (bay toi cho co quai that),
-- khong cum nao co quai thi di vong tron. Neu cum tot nhat lai chinh la cum
-- dang farm (vd: co quai nhung khong giet duoc) thi buoc sang cum ke tiep.
--
-- CUA CHAN CUNG — KHONG CHO NAO DOI CUM MA DI QUA DUOC:
-- con bat ky quai cung loai nao trong K.SwitchMinDist (140 studs) quanh tam cum
-- dang farm thi KHONG doi. `force = true` chi dung khi moc spawn doi / reset
-- (luc do cum cu khong con y nghia nua).
local function advanceCluster(enemyName, force)
    if #clusters == 0 then
        return nil
    end
    if not force then
        -- Cho ~K.SwitchDelay giay sau con quai cuoi cung roi moi doi cum.
        if (tick() - lastKillAt) < (K.SwitchDelay or 1) then
            return nil
        end
        local cur = clusters[clusterIdx]
        if cur and liveNear(enemyName, cur.center, K.SwitchMinDist or 140) > 0 then
            return nil
        end
    end
    local i = pickClusterIndex(enemyName, nil)
    if i < 1 or i == clusterIdx then
        -- Di vong theo thu tu mang. Bo qua cum LE neu con cum CHUNG chua sach
        -- trong K.SoloAfterDist — dung luat "farm le sau cung".
        local n = #clusters
        local soloR = K.SoloAfterDist or 40
        local soloOK = not sharedBusy(enemyName, soloR)
        i = 0
        for step = 1, n do
            local cand = (clusterIdx + step - 1) % n + 1
            if cand ~= clusterIdx and (soloOK or #clusters[cand].pads >= 2) then
                i = cand
                break
            end
        end
        if i < 1 then
            i = (clusterIdx % n) + 1
        end
    end
    return setCluster(i, enemyName)
end

local function clampToHome(dest: Vector3, home: Vector3, radius: number)
    local delta = Vector3.new(dest.X - home.X, 0, dest.Z - home.Z)
    local mag = delta.Magnitude
    local xz
    if mag <= radius then
        xz = Vector3.new(dest.X, 0, dest.Z)
    elseif mag < 1e-4 then
        xz = Vector3.new(home.X, 0, home.Z)
    else
        local u = delta.Unit * radius
        xz = Vector3.new(home.X + u.X, 0, home.Z + u.Z)
    end
    -- Y luon bang spawn Y — khong theo Y quai / player
    return Vector3.new(xz.X, home.Y, xz.Z)
end

----------------------------------------------------------------
-- bring  (chi khi approach / hold)
----------------------------------------------------------------
local KNOCK_CLASS = {
    BodyVelocity = true,
    BodyPosition = true,
    BodyGyro = true,
    BodyAngularVelocity = true,
    LinearVelocity = true,
    AngularVelocity = true,
    VectorForce = true,
    AlignPosition = true,
    AlignOrientation = true,
    Torque = true,
    LineForce = true,
}

local function stripKnock(model)
    for _, v in ipairs(model:GetDescendants()) do
        if KNOCK_CLASS[v.ClassName] then
            v:Destroy()
        end
    end
end

-- KHOA CUNG 100% mot con quai: tat AI, xoa moi luc tac dong, ep vi tri.
-- Goi lai moi frame (tu applyPins tren RunService.Stepped — chay TRUOC physics)
-- nen moi thu tu sinh ra trong frame do deu bi ghi de ngay frame ke tiep.
local function freezeAt(model, dest)
    local hrp = model:FindFirstChild("HumanoidRootPart")
    if not hrp then
        return
    end
    -- 1) Xoa moi luc day / keo / xoay ma game gan them vao (ke ca sau khi bi
    --    danh trung: moi lan trung game lai gan BodyVelocity/AlignPosition...).
    stripKnock(model)
    pcall(function()
        -- 2) AI: khong di, khong nhay, khong tu xoay, khong tu dung day.
        local hum = model:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.WalkSpeed = 0
            hum.JumpPower = 0
            hum.JumpHeight = 0
            hum.AutoRotate = false
            hum.PlatformStand = true
            if K.BringFreezeAI then
                -- Tat han state machine: khong con state nao (chay / nhay /
                -- roi / ragdoll / flying / boi / leo...) duoc phep chay nua.
                pcall(function()
                    hum.EvaluateStateMachine = false
                end)
                pcall(function()
                    hum:SetStateEnabled(Enum.HumanoidStateType.Running, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.RunningNoPhysics, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.Flying, false)
                    hum:ChangeState(Enum.HumanoidStateType.Physics)
                end)
            end
        end
        -- 3) Vector: zero het moi part (khong chi HRP).
        for _, p in ipairs(model:GetDescendants()) do
            if p:IsA("BasePart") then
                p.CanCollide = false
                p.AssemblyLinearVelocity = Vector3.zero
                p.AssemblyAngularVelocity = Vector3.zero
            end
        end
        -- 4) Dat vi tri TRUOC khi neo (anchored thi CFrame van dat duoc, nhung
        --    lam theo thu tu nay de khong bi giat 1 frame).
        hrp.CanCollide = false
        hrp.CFrame = CFrame.new(dest)
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        -- 5) NEO HRP: khong con bat ky luc nao (physics, server impulse, knock)
        --    keo no di du chi 1 stud. Day la lop khoa cung nhat.
        if K.BringAnchor then
            hrp.Anchored = true
        end
    end)
end

-- THA LONG 100% mot con quai: tra het MOI thu ma `freezeAt` da lam.
--
-- KHONG du chi `hrp.Anchored = false`. `freezeAt` da:
--   - ep WalkSpeed/JumpPower/JumpHeight = 0
--   - PlatformStand = true, AutoRotate = false, EvaluateStateMachine = false
--   - TAT moi HumanoidStateType (Running/Jumping/Climbing/FallingDown/...)
--   - CanCollide = false tren moi BasePart
-- De nguyen thi quai bo neo nhung VAN DUNG IM MOT CHO — nhin y nhu "tha roi ma
-- van bi ghim". Phai tra het thi moi goi la tha long 100%.
--
-- Thu tu quan trong: dat lai VI TRI (dang con neo thi CFrame dat duoc) -> tra AI
-- -> tra va cham -> BO NEO sau cung. `home` = moc spawn cua no, tuc vi tri ma
-- server coi la nha cua no; bo neo xong thi server tu dieu khien lai.
local function releaseMob(m, home)
    if typeof(m) ~= "Instance" or m.Parent == nil then
        pinDest[m] = nil
        return
    end
    local hrp = m:FindFirstChild("HumanoidRootPart")
    local hum = m:FindFirstChildOfClass("Humanoid")
    local rec = tagOf(m)
    pcall(function()
        if hrp and home then
            hrp.CFrame = CFrame.new(home)
        end
        if hum then
            -- Tra dung gia tri goc da luu luc ghim; khong co thi lay mac dinh game.
            hum.WalkSpeed = (rec and rec.walk) or 16
            hum.JumpPower = (rec and rec.jump) or 50
            hum.JumpHeight = (rec and rec.jumpH) or 7.2
            hum.AutoRotate = true
            hum.PlatformStand = false
            hum.EvaluateStateMachine = true
            -- Mo lai TUNG state da bi tat trong freezeAt.
            hum:SetStateEnabled(Enum.HumanoidStateType.Running, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.RunningNoPhysics, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.Climbing, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
            hum:SetStateEnabled(Enum.HumanoidStateType.Flying, true)
            hum:ChangeState(Enum.HumanoidStateType.Running)
        end
        for _, p in ipairs(m:GetDescendants()) do
            if p:IsA("BasePart") then
                p.CanCollide = true
            end
        end
        if hrp then
            hrp.CanCollide = true
            hrp.Anchored = false          -- BO NEO CUOI CUNG
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end
    end)
    pinDest[m] = nil
end

-- Nha quai ra: bo neo + tra AI ve binh thuong.
-- Goi khi: tat farm / chet / unhook, VA khi mot con khong con la muc tieu
-- (xem `pinWanted` trong applyPins).
local function releasePins()
    for m in pairs(pinDest) do
        local rec = tagOf(m)
        releaseMob(m, rec and rec.spawn or nil)
    end
end

-- Go nhan "da bring" khoi mot con: xoa Highlight + attribute + record trong
-- `tagged`. Neu chi tha quai ma khong go nhan thi vien Highlight xanh van con
-- dinh tren quai -> nhin nhu van dang bi ghim, va `tagOf` van tra ve `home` cu
-- nen lan bring sau se dung lai moc cu thay vi moc server hien tai.
local function untagMob(m)
    if typeof(m) ~= "Instance" or m.Parent == nil then
        tagged[m] = nil
        return
    end
    pcall(function()
        m:SetAttribute("KeelTagged", nil)
        m:SetAttribute("KeelHomeY", nil)
    end)
    local hl = m:FindFirstChild("KeelTag")
    if hl then
        pcall(function()
            hl:Destroy()
        end)
    end
    tagged[m] = nil
end

-- NUT "RESET QUAI" — tra TOAN BO quai da bring ve dung toa do cua server.
--
-- Thu tu BAT BUOC: tha truoc, go nhan sau. `releaseMob` doc `rec.spawn` va bo
-- AI goc tu `tagOf(m)`; neu go nhan truoc thi no mat luon moc server va chi con
-- cach doan vi tri hien tai -> quai bi ket o tam cum.
local function resetBrought()
    local n = 0
    for _ in pairs(pinDest) do
        n += 1
    end
    releasePins()          -- bo neo + tra vi tri/AI/state/va cham (100% long)
    bringJob = nil         -- khong con keo con nao nua
    clusterEnteredAt = 0   -- dong ho "dung o tam" dem lai tu dau
    lastKillAt = tick()    -- an do tre doi cum mot nhip cho trang thai sach
    for m in pairs(tagged) do
        untagMob(m)
    end
    gcTags()
    return n
end

-- Con quai nay CON la muc tieu khong? Dung CUNG bo loc voi `bringAround`:
--   - thuoc cum dang farm (moc cua no nam trong `clusterAllow`), HOAC
--   - dang o trong ban kinh 140 quanh diem dang dung ("lan ran" — phai giet vi
--     luat 140 cam doi cum khi con quai trong 140).
-- Khong thuoc ca hai => KHONG nham toi nua => phai THA NGAY.
local function pinWanted(m)
    if not next(clusterAllow) then
        return true                  -- che do cu (khong gom cum) -> giu nguyen
    end
    local rec = tagOf(m)
    local home = rec and rec.spawn
    if home then
        local idx = spawnIndexOf(rec.name or "", home)
        if idx > 0 and clusterAllow[idx] then
            return true
        end
    end
    local anchor = bringJob and bringJob.anchor
    local p = partPos(m)
    if anchor and p and (p - anchor).Magnitude <= (K.SwitchMinDist or 140) then
        return true
    end
    return false
end

local function applyPins()
    if not K.Enabled then
        -- Tat farm -> tra het quai ve trang thai binh thuong.
        if next(pinDest) ~= nil then
            releasePins()
        end
        return
    end
    -- Da ghim roi thi GIU GHIM mai: quai da keo ve tam nam yen do cho toi khi
    -- bi giet. Chi `bringAround` moi duoc lay them quai moi, va no chi chay khi
    -- phase la approach/hold — nen dang bay sang cum khac se khong keo them.
    --
    -- BUG CU: doi cum xong, quai cua cum CU van bi neo nam cho o tam cum cu
    -- (lơ lửng, sai cho, khong the spawn lai dung moc). Nay: con nao khong con
    -- la muc tieu thi THA NGAY tai cho, tra ve dung moc cua no.
    for m, dest in pairs(pinDest) do
        if typeof(m) ~= "Instance" or m.Parent == nil then
            pinDest[m] = nil
        else
            local hum = m:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health <= 0 then
                pinDest[m] = nil
            elseif K.ReleaseLoose ~= false and not pinWanted(m) then
                local rec = tagOf(m)
                releaseMob(m, rec and rec.spawn or nil)
            else
                freezeAt(m, dest)
            end
        end
    end
end

local function setBringJob(enemyName, anchor, lockY)
    bringJob = { name = enemyName, anchor = anchor, lockY = lockY }
end

local function bringAround(anchor: Vector3, enemyName: string, lockY: number)
    if farmPhase ~= "approach" and farmPhase ~= "hold" then
        lastPulled = 0
        return 0
    end
    local folder = enemyFolder()
    if not folder then
        lastPulled = 0
        return 0
    end
    local maxD = math.max(K.BringDistance, 40)
    local homeR = math.max(K.SpawnBringRadius, 20)
    -- Che do cum: phai keo duoc quai tu moc XA NHAT trong cum ve tam, va
    -- clamp phai noi ra theo ban kinh cum, neu khong quai se bi giu lai o moc.
    local useCluster = false
    for _ in pairs(clusterAllow) do
        useCluster = true
        break
    end
    local guardR = K.SwitchMinDist or 140
    -- CUA CHAN 140 — ap dung cho MOI che do (cum hay moc don):
    --   "con quai trong 140 studs thi KHONG duoc doi cum/diem khac"
    -- => bat ky con nao trong 140 cung PHAI keo duoc ve diem dang dung. Neu
    -- khong se ket cung: khong giet duoc (ngoai tam danh) ma cung khong duoc di.
    maxD = math.max(maxD, clusterRadius + 40, guardR)
    homeR = math.max(homeR, clusterRadius + 6, guardR)
    local alpha = math.clamp(K.BringSmooth, 0.06, 0.45)
    local pack = {}
    for _, m in ipairs(folder:GetChildren()) do
        if isLiveEnemy(m, enemyName) then
            local hrp = m:FindFirstChild("HumanoidRootPart")
            if hrp then
                local home = homeOf(m, enemyName)
                -- CHOT "NHA" ngay khi quai con o moc cua no. Neu khong, sau khi
                -- bi ghim vao tam thi homeOf se suy tu VI TRI -> nha doi -> cum
                -- sai -> clusterAllow loc sai -> quai bi tha ra chay lung tung.
                if home and not tagOf(m) then
                    markMob(m, home, enemyName)
                end
                -- Chi keo quai thuoc DUNG cum dang farm: mot moc spawn khong
                -- bao gio bi dung chung cho 2 cum tro len.
                --
                -- NGOAI LE BAT BUOC: quai nao dang dung trong ban kinh 140
                -- studs quanh tam (guardR) thi coi nhu "lan ran" cua cum nay va
                -- PHAI keo ve — vi luat doi cum la con quai trong 140 studs thi
                -- khong duoc doi, nen no phai giet duoc tai day.
                local allowed = true
                local d = (hrp.Position - anchor).Magnitude
                if home and useCluster then
                    allowed = clusterAllow[spawnIndexOf(enemyName, home)] == true
                    if not allowed and d <= guardR then
                        allowed = true
                    end
                end
                if home and allowed then
                    if d <= maxD then
                        table.insert(pack, { model = m, hrp = hrp, home = home })
                    end
                end
            end
        end
    end
    local n = #pack
    lastPulled = n
    if n == 0 then
        return 0
    end
    table.sort(pack, function(a, b)
        local ta = tagOf(a.model)
        local tb = tagOf(b.model)
        local sa = ta and ta.slot or 0
        local sb = tb and tb.slot or 0
        return sa < sb
    end)
    local ring = (n <= 1) and 0 or math.clamp(2.8 + n * 0.85, 2.8, 14)
    for i, item in ipairs(pack) do
        local angle = (2 * math.pi * (i - 1)) / n
        local spread = Vector3.new(math.cos(angle) * ring, 0, math.sin(angle) * ring)
        local dest = Vector3.new(anchor.X, item.home.Y, anchor.Z) + spread
        dest = clampToHome(dest, item.home, homeR)
        local hrp = item.hrp
        -- KHOA CUNG: dat THANG vao dich, khong con keo muot (Lerp). Truoc day
        -- khi xa > 8 studs thi noi suy dan -> quai "bay" qua roi moi dong.
        -- Gio chi con 2 che do: snap (mac dinh) hoac Lerp (neu tat BringSnap).
        if not K.BringSnap then
            local d = (hrp.Position - dest).Magnitude
            if d > 8 then
                local fade = 1 - math.clamp(d / math.max(maxD, 1), 0, 1)
                local t = math.max(alpha, 0.2) * (0.35 + 0.65 * fade)
                local stepped = hrp.Position:Lerp(dest, t)
                dest = Vector3.new(stepped.X, dest.Y, stepped.Z)
            end
        end
        pinDest[item.model] = dest
        freezeAt(item.model, dest)
    end
    -- Vua doi cho quai -> moi vi tri trong snapshot deu cu. Vong goi ben ngoai
    -- (`farmOnce`) do lai near80 / near140 NGAY SAU ham nay, nen phai quet lai,
    -- neu khong se doc vi tri TRUOC khi keo quai ve.
    invalidateSnapshot()
    return n
end

bind(RunService.Stepped, function()
    -- applyPins ep CFrame tung con quai -> vi tri trong snapshot vua cu di.
    invalidateSnapshot()
    applyPins()
end)
bind(RunService.Heartbeat, function()
    if not K.Enabled then
        return
    end
    if (farmPhase == "approach" or farmPhase == "hold") and bringJob and bringJob.anchor and bringJob.name then
        invalidateSnapshot()
        bringAround(bringJob.anchor, bringJob.name, bringJob.lockY)
    end
end)

----------------------------------------------------------------
-- hop / intercept / kill watch
----------------------------------------------------------------
local function gcKnown()
    for m in pairs(knownMobs) do
        if typeof(m) ~= "Instance" or m.Parent == nil then
            knownMobs[m] = nil
        end
    end
    for m, hp in pairs(healthWatch) do
        if typeof(m) ~= "Instance" or m.Parent == nil then
            if hp and hp > 0 then
                lastKillAt = tick()
            end
            healthWatch[m] = nil
            knownMobs[m] = nil
        end
    end
end

local function watchKills(enemyName)
    gcKnown()

    local liveList = listEnemies(enemyName)

    for _, m in ipairs(liveList) do
        local hum = m:FindFirstChildOfClass("Humanoid")
        if hum then
            local prev = healthWatch[m]
            if prev and prev > 0 and hum.Health <= 0 then
                lastKillAt = tick()
                knownMobs[m] = nil
            end
            healthWatch[m] = hum.Health
        end
    end
end

local function commitPad(pos, name)
    local changed = true
    if committed and committed.name == name and committed.pos and (committed.pos - pos).Magnitude < 6 then
        changed = false
    end
    committed = { pos = pos, lockY = pos.Y, name = name }
    return changed
end

local function taggedCount(enemyName)
    local n = 0
    for m, t in pairs(tagged) do
        if typeof(m) == "Instance" and typeof(t) == "table" and t.name == enemyName then
            if m.Parent and isLiveEnemy(m, enemyName) then
                n += 1
            end
        end
    end
    return n
end

-- Bay THANG toi goal. Khong be lai / doi muc tieu giua duong: moi lan doi
-- muc tieu lai la mot lan "keo tui lum", nen gio chi co 1 dich duy nhat la
-- tam cum. Xong cum nay moi di cum khac.
local function farmTween(goal: Vector3, enemyName: string, canBring: boolean)
    if not alive() then
        return false
    end
    tweenToken += 1
    local my = tweenToken
    releaseHold()
    setNoclip(true)
    local h0 = humanoid()
    if h0 then
        h0:ChangeState(Enum.HumanoidStateType.Flying)
        h0.AutoRotate = false
    end
    while K.Enabled and my == tweenToken and alive() do
        local hrp = root()
        if not hrp then
            break
        end

        local dist = (goal - hrp.Position).Magnitude

        -- Bring CHI bat dau khi da vao tam approach cua tam cum.
        if canBring and dist <= approachRadius() then
            setPhase("approach")
            if committed then
                setBringJob(committed.name, committed.pos, committed.lockY)
            end
        else
            setPhase("travel")
        end

        if dist <= 5 then
            hrp.CFrame = CFrame.new(goal)
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            break
        end
        local dt = RunService.Heartbeat:Wait()
        local step = math.max(K.TweenSpeed, 40) * dt
        local delta = goal - hrp.Position
        dist = delta.Magnitude
        if step >= dist then
            hrp.CFrame = CFrame.new(goal)
        else
            hrp.CFrame = CFrame.new(hrp.Position + delta.Unit * step)
        end
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end
    local h1 = humanoid()
    if h1 then
        h1.AutoRotate = true
    end
    return alive() and my == tweenToken
end

----------------------------------------------------------------
-- start quest after arriving at NPC
----------------------------------------------------------------
local function startQuest(q)
    local ok, ret = pcall(function()
        return CommF_:InvokeServer("StartQuest", q.name, q.index)
    end)
    return ok, ret
end

local function abandonQuest()
    pcall(function()
        CommF_:InvokeServer("AbandonQuest")
    end)
end

----------------------------------------------------------------
-- overlay: status (trai) + settings nho (phai)
----------------------------------------------------------------
-- Trang thai quy trinh "Quet spawn". Khai bao O DAY (truoc phan GUI) vi nut
-- "Quet spawn" can tu reset no khi bat dau phien moi — neu de trong ham quet
-- (sau GUI) thi nut khong cham toi duoc, va bam huy giua pha "cho spawn" roi
-- bam lai se nhay thang toi buoc gom (bo qua pha danh le).
local SCAN = { phase = "kill", killedAt = 0, lastLive = -1, lastChangeAt = 0 }

local ACCENT = Color3.fromRGB(126, 162, 182)
local INK = Color3.fromRGB(12, 13, 15)
local PAPER = Color3.fromRGB(236, 232, 225)
local MUTED = Color3.fromRGB(168, 164, 154)
local CHIP = Color3.fromRGB(36, 38, 42)

local gui = Instance.new("ScreenGui")
gui.Name = "KeelFarm"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 120
gui.Parent = LP:WaitForChild("PlayerGui")

local function corner(inst, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r)
    c.Parent = inst
    return c
end

local function stroke(inst, t)
    local s = Instance.new("UIStroke")
    s.Color = ACCENT
    s.Transparency = t or 0.7
    s.Thickness = 1
    s.Parent = inst
    return s
end

local panel = Instance.new("Frame")
panel.Name = "Status"
panel.Size = UDim2.fromOffset(268, 168)
panel.Position = UDim2.fromOffset(16, 72)
panel.BackgroundColor3 = INK
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.Parent = gui
corner(panel, 14)
stroke(panel)

local uiPad = Instance.new("UIPadding")
uiPad.PaddingTop = UDim.new(0, 12)
uiPad.PaddingBottom = UDim.new(0, 12)
uiPad.PaddingLeft = UDim.new(0, 14)
uiPad.PaddingRight = UDim.new(0, 14)
uiPad.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Size = UDim2.new(1, -70, 0, 20)
title.Font = Enum.Font.GothamMedium
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = PAPER
title.Text = "Keel"
title.Parent = panel

local toggle = Instance.new("TextButton")
toggle.Size = UDim2.fromOffset(58, 24)
toggle.Position = UDim2.new(1, -58, 0, -1)
toggle.BackgroundColor3 = ACCENT
toggle.TextColor3 = INK
toggle.Font = Enum.Font.GothamMedium
toggle.TextSize = 11
toggle.Text = "ON"
toggle.AutoButtonColor = false
toggle.Parent = panel
corner(toggle, 8)

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Position = UDim2.fromOffset(0, 30)
status.Size = UDim2.new(1, 0, 1, -30)
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextYAlignment = Enum.TextYAlignment.Top
status.TextColor3 = MUTED
status.TextWrapped = true
status.Text = "Dang khoi dong..."
status.Parent = panel

local function paintToggle()
    if K.Enabled then
        toggle.Text = "ON"
        toggle.BackgroundColor3 = ACCENT
        toggle.TextColor3 = INK
    else
        toggle.Text = "OFF"
        toggle.BackgroundColor3 = CHIP
        toggle.TextColor3 = MUTED
        setPhase("idle")
        releaseHold()
        releasePins()
        setNoclip(false)
    end
end
toggle.MouseButton1Click:Connect(function()
    K.Enabled = not K.Enabled
    paintToggle()
end)
-- Load script xong farm OFF -> phai ve dung trang thai OFF ngay, khong de nut
-- hien "ON" trong khi K.Enabled = false.
paintToggle()

local function setStatus(lines)
    status.Text = table.concat(lines, "\
")
end

-- settings panel, ben phai
local setOpen = true
local setFrame = Instance.new("Frame")
setFrame.Name = "Settings"
setFrame.AnchorPoint = Vector2.new(1, 0.5)
setFrame.Position = UDim2.new(1, -16, 0.5, 0)
setFrame.Size = UDim2.fromOffset(228, 600)
setFrame.BackgroundColor3 = INK
setFrame.BackgroundTransparency = 0.08
setFrame.BorderSizePixel = 0
setFrame.Parent = gui
corner(setFrame, 14)
stroke(setFrame)

local setPad = Instance.new("UIPadding")
setPad.PaddingTop = UDim.new(0, 12)
setPad.PaddingBottom = UDim.new(0, 12)
setPad.PaddingLeft = UDim.new(0, 12)
setPad.PaddingRight = UDim.new(0, 12)
setPad.Parent = setFrame

local setTitle = Instance.new("TextLabel")
setTitle.BackgroundTransparency = 1
setTitle.Size = UDim2.new(1, -52, 0, 20)
setTitle.Font = Enum.Font.GothamMedium
setTitle.TextSize = 13
setTitle.TextXAlignment = Enum.TextXAlignment.Left
setTitle.TextColor3 = PAPER
setTitle.Text = "Settings"
setTitle.Parent = setFrame

local hideBtn = Instance.new("TextButton")
hideBtn.Size = UDim2.fromOffset(48, 22)
hideBtn.Position = UDim2.new(1, -48, 0, -1)
hideBtn.BackgroundColor3 = CHIP
hideBtn.TextColor3 = PAPER
hideBtn.Font = Enum.Font.GothamMedium
hideBtn.TextSize = 11
hideBtn.Text = "HIDE"
hideBtn.AutoButtonColor = false
hideBtn.Parent = setFrame
corner(hideBtn, 7)

-- ScrollingFrame (khong phai Frame): danh sach settings + nut "Quet spawn" o cuoi
-- co the dai hon chieu cao panel. Frame thuong se CAT MAT nut do -> nguoi dung
-- khong thay nut nao. AutomaticCanvasSize = Y de canvas tu gian theo noi dung.
local body = Instance.new("ScrollingFrame")
body.Name = "Body"
body.BackgroundTransparency = 1
body.Position = UDim2.fromOffset(0, 28)
body.Size = UDim2.new(1, 0, 1, -28)
body.BorderSizePixel = 0
body.ScrollBarThickness = 3
body.ScrollBarImageColor3 = MUTED
body.ScrollingDirection = Enum.ScrollingDirection.Y
body.CanvasSize = UDim2.new(0, 0, 0, 0)
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.Parent = setFrame

local list = Instance.new("UIListLayout")
list.FillDirection = Enum.FillDirection.Vertical
list.Padding = UDim.new(0, 6)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = body

local function stepper(label, get, set, step, digits, parent)
    local host = parent or body
    local row = Instance.new("Frame")
    row.BackgroundTransparency = 1
    row.Size = UDim2.new(1, 0, 0, 26)
    row.Parent = host

    local name = Instance.new("TextLabel")
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, -96, 1, 0)
    name.Font = Enum.Font.Gotham
    name.TextSize = 12
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.TextColor3 = MUTED
    name.Text = label
    name.Parent = row

    local val = Instance.new("TextLabel")
    val.BackgroundTransparency = 1
    val.Size = UDim2.fromOffset(40, 26)
    val.Position = UDim2.new(1, -64, 0, 0)
    val.Font = Enum.Font.GothamMedium
    val.TextSize = 12
    val.TextColor3 = PAPER
    val.Parent = row

    local function paint()
        local n = get()
        if digits and digits > 0 then
            val.Text = string.format("%." .. digits .. "f", n)
        else
            val.Text = tostring(math.round(n))
        end
    end

    local function mk(txt, x, delta)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(22, 22)
        b.Position = UDim2.new(1, x, 0.5, -11)
        b.BackgroundColor3 = CHIP
        b.TextColor3 = PAPER
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 13
        b.Text = txt
        b.AutoButtonColor = false
        b.Parent = row
        corner(b, 6)
        b.MouseButton1Click:Connect(function()
            local n = get() + delta
            n = math.round(n / step) * step
            if n < step then n = step end
            set(n)
            paint()
        end)
    end
    mk("-", -90, -step)
    mk("+", -22, step)
    paint()
end

stepper("Tween", function()
    return K.TweenSpeed
end, function(n)
    K.TweenSpeed = n
end, 10, 0)

stepper("Bring dist", function()
    return K.BringDistance
end, function(n)
    K.BringDistance = n
end, 10, 0)

stepper("Bring start", function()
    return K.BringStartDist
end, function(n)
    K.BringStartDist = n
end, 5, 0)

stepper("Cum r", function()
    return K.ClusterMaxRadius
end, function(n)
    K.ClusterMaxRadius = n
    clusterSig = ""
end, 10, 30)

stepper("Cum dwell", function()
    return K.ClusterDwell
end, function(n)
    K.ClusterDwell = n
end, 1, 0)

stepper("Spawn R", function()
    return K.SpawnBringRadius
end, function(n)
    K.SpawnBringRadius = n
end, 10, 0)

stepper("Y offset", function()
    return K.FarmYOffset
end, function(n)
    K.FarmYOffset = n
end, 1, 0)

stepper("Smooth", function()
    return K.BringSmooth
end, function(n)
    K.BringSmooth = n
end, 0.01, 2)

stepper("Stall s", function()
    return K.StallSeconds
end, function(n)
    K.StallSeconds = n
end, 1, 0)

local function flagRow(label, get, set, parent)
    local host = parent or body
    local row = Instance.new("Frame")
    row.BackgroundTransparency = 1
    row.Size = UDim2.new(1, 0, 0, 26)
    row.Parent = host
    local name = Instance.new("TextLabel")
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, -58, 1, 0)
    name.Font = Enum.Font.Gotham
    name.TextSize = 12
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.TextColor3 = MUTED
    name.Text = label
    name.Parent = row
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(50, 22)
    b.Position = UDim2.new(1, -50, 0.5, -11)
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 11
    b.AutoButtonColor = false
    b.Parent = row
    corner(b, 7)
    local function paint()
        if get() then
            b.Text = "ON"
            b.BackgroundColor3 = ACCENT
            b.TextColor3 = INK
        else
            b.Text = "OFF"
            b.BackgroundColor3 = CHIP
            b.TextColor3 = MUTED
        end
    end
    b.MouseButton1Click:Connect(function()
        set(not get())
        paint()
    end)
    paint()
    -- Tra ve `paint` de noi khac (vd nut Quet spawn) ep lai trang thai nut
    -- khi no tu doi K.AutoAttack.
    return paint
end

flagRow("Skip boss", function()
    return K.SkipBoss
end, function(v)
    K.SkipBoss = v
end)

flagRow("Fallback", function()
    return K.FallbackAny
end, function(v)
    K.FallbackAny = v
end)

flagRow("Gom cum", function()
    return K.UseClusters
end, function(v)
    K.UseClusters = v
    clusterSig = ""
end)

-- Tat = bo neo HRP (quai chi bi ep vi tri moi frame, van co the bi day nhe).
-- Bat = khoa cung 100%, khong luc nao keo quai di duoc.
flagRow("Neo quai", function()
    return K.BringAnchor
end, function(v)
    K.BringAnchor = v
    if not v then
        releasePins()
    end
end)

-- Chon loai trang bi tu dong cam khi farm: bam de xoay vong
-- OFF -> MELEE -> FRUIT -> SWORD -> GUN -> OFF
local function picker(label, get, set, options)
    local row = Instance.new("Frame")
    row.BackgroundTransparency = 1
    row.Size = UDim2.new(1, 0, 0, 26)
    row.Parent = body

    local name = Instance.new("TextLabel")
    name.BackgroundTransparency = 1
    name.Size = UDim2.new(1, -104, 1, 0)
    name.Font = Enum.Font.Gotham
    name.TextSize = 12
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.TextColor3 = MUTED
    name.Text = label
    name.Parent = row

    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(96, 22)
    b.Position = UDim2.new(1, -96, 0.5, -11)
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 11
    b.AutoButtonColor = false
    b.Parent = row
    corner(b, 7)

    local function paint()
        local cur = get()
        if cur and cur ~= "none" then
            b.Text = string.upper(cur)
            b.BackgroundColor3 = ACCENT
            b.TextColor3 = INK
        else
            b.Text = "OFF"
            b.BackgroundColor3 = CHIP
            b.TextColor3 = MUTED
        end
    end

    b.MouseButton1Click:Connect(function()
        local cur = get()
        local idx = 0
        for i, v in ipairs(options) do
            if v == cur then
                idx = i
                break
            end
        end
        set(options[idx % #options + 1])
        paint()
    end)
    paint()
end

flagRow("Auto Haki", function()
    return K.AutoHaki
end, function(v)
    K.AutoHaki = v
end)

picker("Auto equip", function()
    return K.AutoEquip
end, function(v)
    K.AutoEquip = v
end, AH.WANTS)

----------------------------------------------------------------
-- BANG AURA ATTACK (panel rieng, ben TRAI, duoi bang trang thai)
----------------------------------------------------------------
-- LUU Y NGAN SACH LOCAL: Lua chi cho 200 local moi chunk. Phan dung panel nay
-- chi can song trong luc dung, nen boc trong `do ... end` — ra khoi block la
-- giai phong, khong tinh vao 200. Chi `AURA` (frame/body) song tiep vi con
-- duoc dung o cac hang ben duoi.
local AURA = { open = true }
do
    AURA.frame = Instance.new("Frame")
    AURA.frame.Name = "Aura"
    AURA.frame.Position = UDim2.fromOffset(16, 256)
    AURA.frame.Size = UDim2.fromOffset(268, 292)
    AURA.frame.BackgroundColor3 = INK
    AURA.frame.BackgroundTransparency = 0.08
    AURA.frame.BorderSizePixel = 0
    AURA.frame.Parent = gui
    corner(AURA.frame, 14)
    stroke(AURA.frame)

    local auraPad = Instance.new("UIPadding")
    auraPad.PaddingTop = UDim.new(0, 12)
    auraPad.PaddingBottom = UDim.new(0, 12)
    auraPad.PaddingLeft = UDim.new(0, 14)
    auraPad.PaddingRight = UDim.new(0, 14)
    auraPad.Parent = AURA.frame

    local auraTitle = Instance.new("TextLabel")
    auraTitle.BackgroundTransparency = 1
    auraTitle.Size = UDim2.new(1, -52, 0, 20)
    auraTitle.Font = Enum.Font.GothamMedium
    auraTitle.TextSize = 13
    auraTitle.TextXAlignment = Enum.TextXAlignment.Left
    auraTitle.TextColor3 = PAPER
    auraTitle.Text = "Aura attack"
    auraTitle.Parent = AURA.frame

    local auraHide = Instance.new("TextButton")
    auraHide.Size = UDim2.fromOffset(48, 22)
    auraHide.Position = UDim2.new(1, -48, 0, -1)
    auraHide.BackgroundColor3 = CHIP
    auraHide.TextColor3 = PAPER
    auraHide.Font = Enum.Font.GothamMedium
    auraHide.TextSize = 11
    auraHide.Text = "HIDE"
    auraHide.AutoButtonColor = false
    auraHide.Parent = AURA.frame
    corner(auraHide, 7)

    AURA.body = Instance.new("ScrollingFrame")
    AURA.body.Name = "Body"
    AURA.body.BackgroundTransparency = 1
    AURA.body.Position = UDim2.fromOffset(0, 28)
    AURA.body.Size = UDim2.new(1, 0, 1, -28)
    AURA.body.BorderSizePixel = 0
    AURA.body.ScrollBarThickness = 3
    AURA.body.ScrollBarImageColor3 = MUTED
    AURA.body.ScrollingDirection = Enum.ScrollingDirection.Y
    AURA.body.CanvasSize = UDim2.new(0, 0, 0, 0)
    AURA.body.AutomaticCanvasSize = Enum.AutomaticSize.Y
    AURA.body.Parent = AURA.frame

    local auraList = Instance.new("UIListLayout")
    auraList.FillDirection = Enum.FillDirection.Vertical
    auraList.Padding = UDim.new(0, 6)
    auraList.SortOrder = Enum.SortOrder.LayoutOrder
    auraList.Parent = AURA.body

    local auraTab = Instance.new("TextButton")
    auraTab.Name = "AuraTab"
    auraTab.Position = UDim2.fromOffset(16, 256)
    auraTab.Size = UDim2.fromOffset(88, 30)
    auraTab.BackgroundColor3 = INK
    auraTab.BackgroundTransparency = 0.08
    auraTab.TextColor3 = PAPER
    auraTab.Font = Enum.Font.GothamMedium
    auraTab.TextSize = 11
    auraTab.Text = "AURA"
    auraTab.AutoButtonColor = false
    auraTab.Visible = false
    auraTab.Parent = gui
    corner(auraTab, 10)
    stroke(auraTab)

    auraHide.MouseButton1Click:Connect(function()
        AURA.open = false
        AURA.frame.Visible = false
        auraTab.Visible = true
    end)
    auraTab.MouseButton1Click:Connect(function()
        AURA.open = true
        AURA.frame.Visible = true
        auraTab.Visible = false
    end)
end

-- Nut bat/tat aura. Giu `paint` lai de nut "Quet spawn" ep lai trang thai nut
-- khi no tu bat K.AutoAttack len (khong co aura thi khong giet duoc quai).
local paintAura = flagRow("Aura attack", function()
    return K.AutoAttack
end, function(v)
    K.AutoAttack = v
end, AURA.body)

stepper("Tam aura", function()
    return K.AttackRange
end, function(n)
    K.AttackRange = n
end, 5, 0, AURA.body)

stepper("Nhip ms", function()
    return math.floor((K.AuraTick or 0.016) * 1000 + 0.5)
end, function(n)
    K.AuraTick = n / 1000
end, 4, 0, AURA.body)

flagRow("Duong 1 Net", function()
    return K.AuraFast
end, function(v)
    K.AuraFast = v
end, AURA.body)

flagRow("Duong 2 Hac", function()
    return K.AuraHac
end, function(v)
    K.AuraHac = v
end, AURA.body)

flagRow("Duong 3 Combat", function()
    return K.AuraCombat
end, function(v)
    K.AuraCombat = v
end, AURA.body)

flagRow("Chi quai farm", function()
    return K.AuraOnlyFarm
end, function(v)
    K.AuraOnlyFarm = v
end, AURA.body)

-- Nut thu cong: ep bat lai Haki Vu Trang ngay, bo qua bo nho "da thu".
-- (Cong tac Auto Haki nam trong bang Settings.)
-- Hien luon trang thai ma script DOC DUOC, de con biet dau hieu nao dung:
-- neu nut ghi "dang TAT" trong khi trong game haki dang bat thi dau hieu doc
-- trang thai dang sai ten -> bao lai de chinh.
local hakiBtn = Instance.new("TextButton")
hakiBtn.Name = "ForceHaki"
hakiBtn.Size = UDim2.new(1, 0, 0, 28)
hakiBtn.BackgroundColor3 = ACCENT
hakiBtn.TextColor3 = INK
hakiBtn.Font = Enum.Font.GothamMedium
hakiBtn.TextSize = 11
hakiBtn.Text = "Bat lai Haki"
hakiBtn.AutoButtonColor = false
hakiBtn.Parent = AURA.body
corner(hakiBtn, 8)
stroke(hakiBtn, 0.55)

hakiBtn.MouseButton1Click:Connect(function()
    local wasOn = AH.hakiActive()
    local ok = AH.forceHaki()
    -- Hien luon chan doan: neu trong game haki DANG bat ma dong duoi bao
    -- HasBuso=false thi dau hieu doc trang thai da sai -> bao de chinh tiep.
    local head = ok and "Da gui lenh bat" or "KHONG goi duoc remote"
    hakiBtn.Text = head .. "  ·  " .. AH.hakiDiag()
    task.delay(4, function()
        hakiBtn.Text = wasOn and "Haki: dang BAT" or "Bat lai Haki"
    end)
end)

----------------------------------------------------------------
-- NUT "QUET SPAWN" (nam trong bang Settings)
----------------------------------------------------------------
local scanBtn = Instance.new("TextButton")
scanBtn.Name = "ScanSpawn"
scanBtn.Size = UDim2.new(1, 0, 0, 30)
scanBtn.BackgroundColor3 = ACCENT
scanBtn.TextColor3 = INK
scanBtn.Font = Enum.Font.GothamMedium
scanBtn.TextSize = 11
scanBtn.Text = "Quet spawn point"
scanBtn.AutoButtonColor = false
-- Moi hang setting deu LayoutOrder = 0. Dat so ro rang cho 2 nut de chung LUON
-- nam cuoi danh sach, khong phu thuoc vao thu tu chen (tie-break khong dam bao).
scanBtn.LayoutOrder = 90
scanBtn.Parent = body
corner(scanBtn, 8)
stroke(scanBtn, 0.55)

scanBtn.MouseButton1Click:Connect(function()
    if K.ScanRun then
        -- Bam lan 2 = huy giua duong.
        K.ScanRun = false
        scanBtn.Text = "Quet spawn point"
        return
    end
    K.ScanRun = true
    -- Phien quet MOI: dua may trang thai ve dau. Neu khong, bam huy giua pha
    -- "cho spawn" roi bam lai se thay `phase` cu = "wait" + `killedAt` cu =>
    -- nhay thang toi buoc gom, bo qua pha danh le.
    SCAN.phase = "kill"
    SCAN.killedAt = 0
    SCAN.lastLive = -1
    SCAN.lastChangeAt = 0
    if not K.AutoAttack then
        K.AutoAttack = true       -- khong co aura thi khong giet duoc quai
        paintAura()
    end
    K.Enabled = true              -- quy trinh quet can farm loop chay
    paintToggle()
    scanBtn.Text = "DANG QUET..."
end)

----------------------------------------------------------------
-- NUT "RESET QUAI" (nam trong bang Settings)
-- Tra TOAN BO quai da bring ve dung toa do hien tai cua server va tha long 100%.
-- Dung khi quai bi keo ve tam roi ket o do (doi cum / tat farm giua duong).
----------------------------------------------------------------
local resetBtn = Instance.new("TextButton")
resetBtn.Name = "ResetBrought"
resetBtn.Size = UDim2.new(1, 0, 0, 30)
resetBtn.BackgroundColor3 = Color3.fromRGB(176, 108, 96)
resetBtn.TextColor3 = INK
resetBtn.Font = Enum.Font.GothamMedium
resetBtn.TextSize = 11
resetBtn.Text = "Reset quai da bring"
resetBtn.AutoButtonColor = false
resetBtn.LayoutOrder = 91
resetBtn.Parent = body
corner(resetBtn, 8)
stroke(resetBtn, 0.55)

resetBtn.MouseButton1Click:Connect(function()
    local n = resetBrought()
    resetBtn.Text = "Da tra " .. tostring(n) .. " con ve toa do server"
    task.delay(2.5, function()
        resetBtn.Text = "Reset quai da bring"
    end)
end)

----------------------------------------------------------------
-- BOOST FPS  (nam trong bang Settings)
----------------------------------------------------------------
-- GUI nam TRUOC phan MAP OPTIMIZER trong file, nen KHONG duoc tham chieu `Opt`
-- (local khai bao sau -> se thanh global nil). Cau noi la bang `K`:
--   K.Optimize / K.StrongOptimize / K.BoostRamp  <- GUI ghi, optimizer doc
--   K.BoostInfo                                  -> optimizer ghi, GUI doc
--   K.BoostForce                                 -> GUI tang len de xin boost ngay
flagRow("Boost FPS", function()
    return K.Optimize
end, function(v)
    K.Optimize = v
    -- Bat lai thi xin mot luot ngay, khong phai doi het nhip.
    if v then K.BoostForce = (K.BoostForce or 0) + 1 end
end)

flagRow("Boost manh", function()
    return K.StrongOptimize
end, function(v)
    K.StrongOptimize = v
    if v then K.BoostForce = (K.BoostForce or 0) + 1 end
end)

-- Do FPS thuc (khung hinh/giay). Vong lap nay PHAI thuc day moi frame de dem,
-- nen no khong ton them gi dang ke: mot lan Wait() + vai phep tinh.
-- Lam muot bang trung binh truot de so khong nhay loan moi frame.
local FPS = { v = 0 }
task.spawn(function()
    while true do
        local t0 = tick()
        RunService.Heartbeat:Wait()
        local dt = tick() - t0
        if dt > 0 then
            local inst = 1 / dt
            FPS.v = (FPS.v == 0) and inst or (FPS.v * 0.9 + inst * 0.1)
        end
    end
end)

local boostBtn = Instance.new("TextButton")
boostBtn.Name = "BoostFps"
boostBtn.Size = UDim2.new(1, 0, 0, 30)
boostBtn.BackgroundColor3 = ACCENT
boostBtn.TextColor3 = INK
boostBtn.Font = Enum.Font.GothamMedium
boostBtn.TextSize = 11
boostBtn.Text = "Boost ngay"
boostBtn.AutoButtonColor = false
boostBtn.LayoutOrder = 92
boostBtn.Parent = body
corner(boostBtn, 8)
stroke(boostBtn, 0.55)

-- Hien so lieu song: FPS + so luot + ms luot cuoi + so part da don.
-- Bam = ep chay mot luot boost ngay (tang K.BoostForce).
task.spawn(function()
    while true do
        task.wait(0.5)
        local info = K.BoostInfo or {}
        local head = info.on and "BAT" or "TAT"
        boostBtn.Text = string.format("%s  FPS %.0f  ·  %d luot %.0fms  ·  -%d part",
            head, FPS.v, info.runs or 0, info.ms or 0, info.removed or 0)
    end
end)

boostBtn.MouseButton1Click:Connect(function()
    K.BoostForce = (K.BoostForce or 0) + 1
    boostBtn.Text = "Dang boost..."
    -- Neu boost dang tat thi bat len, neu khong bam se khong thay gi doi.
    if not K.Optimize then K.Optimize = true end
    task.delay(1.5, function()
        local info = K.BoostInfo or {}
        boostBtn.Text = string.format("Xong  ·  %.0fms  ·  -%d part",
            info.ms or 0, info.removed or 0)
    end)
end)

local tab = Instance.new("TextButton")
tab.Name = "SetTab"tab.AnchorPoint = Vector2.new(1, 0.5)
tab.Position = UDim2.new(1, -16, 0.5, 0)
tab.Size = UDim2.fromOffset(36, 88)
tab.BackgroundColor3 = INK
tab.BackgroundTransparency = 0.08
tab.TextColor3 = PAPER
tab.Font = Enum.Font.GothamMedium
tab.TextSize = 11
tab.Text = "S\
E\
T"
tab.TextWrapped = true
tab.AutoButtonColor = false
tab.Visible = false
tab.Parent = gui
corner(tab, 10)
stroke(tab)

local function applySetOpen()
    setFrame.Visible = setOpen
    tab.Visible = not setOpen
    hideBtn.Text = "HIDE"
end

hideBtn.MouseButton1Click:Connect(function()
    setOpen = false
    applySetOpen()
end)
tab.MouseButton1Click:Connect(function()
    setOpen = true
    applySetOpen()
end)

----------------------------------------------------------------
-- main loop
----------------------------------------------------------------
local lastAccept = 0
local lastBookName = nil

local function resetBook(enemyName)
    lastBookName = enemyName
    committed = nil
    table.clear(knownMobs)
    table.clear(healthWatch)
    lastKillAt = tick()
    -- Loai quai doi -> moc spawn khac -> gom cum lai tu dau.
    clusters = {}
    clusterSig = ""
    clusterIdx = 0
    clusterLocked = false
    clusterEnteredAt = 0
    clusterRadius = 0
    clusterAllow = {}
    ensureSpawns(enemyName)
    paintSpawnMarks(enemyName)
end

----------------------------------------------------------------
-- QUET TONG DIEM SPAWN  (nut "Quet spawn" trong bang Settings)
----------------------------------------------------------------
-- Vi sao can: map khong co `_WorldOrigin/EnemySpawns` thi moc spawn phai SUY TU
-- vi tri quai dang song (xem `ensureClusters`). Muon thay HET moc thi moi moc
-- phai co mot con dang dung o do. => Giet het quai (danh le, KHONG bring), cho
-- spawn lai, roi gom lai toan bo.
--
-- 3 pha:  kill -> wait -> gom
--   kill: bay toi tung con dang song, giet NGAY TAI CHO. Khong bring: bring se
--         keo quai khoi moc, dung thu khong duoc lam o day.
--   wait: cho K.ScanWait giay de quai spawn lai DUNG moc cua chung.
--   gom : quet the gioi + suy tu vi tri quai -> TONG moc spawn -> gom cum lai.
--
-- `SCAN` khai bao o dau phan GUI (nut can reset no) — xem chu thich tai do.

-- Gop 2 nguon moc: moc chinh thuc trong `_WorldOrigin`, va moc SUY TU vi tri
-- quai dang song. Tra ve (danh sach, so moc moi tim duoc tu quai).
local function collectAllSpawns(enemyName)
    local list = scanWorldSpawns(enemyName)
    local fromMobs = 0
    for _, m in ipairs(listEnemies(enemyName)) do
        local home = homeOf(m, enemyName) or partPos(m)
        if home and uniquePush(list, home) then
            fromMobs = fromMobs + 1
        end
    end
    return list, fromMobs
end

local function scanStep(enemyName, lv)
    if SCAN.phase == "kill" then
        -- Bo moi ghim tu phien farm truoc. Quai bi ghim nam chet o tam cum cu ->
        -- phai tha ra de chung ve dung moc cua minh. Re (pinDest thuong rong).
        releasePins()
        local hrp = root()
        local here = hrp and hrp.Position or Vector3.zero
        local mob, md = nearestEnemy(enemyName, here)
        local live = #listEnemies(enemyName)
        -- Watchdog "khong tien trien": so quai khong doi trong bao lau. Tu arm
        -- (lan goi dau luon thay doi tu -1), nen khong can moc thoi gian bat dau
        -- — bam huy giua duong roi bam lai van dung.
        if live ~= SCAN.lastLive then
            SCAN.lastLive = live
            SCAN.lastChangeAt = tick()
        end
        local stalled = (tick() - SCAN.lastChangeAt) > math.max(K.ScanStuck or 30, 10)
        if not mob or stalled then
            -- Het quai (hoac qua lau) -> sang pha cho spawn lai.
            SCAN.phase = "wait"
            SCAN.killedAt = tick()
            setPhase("idle")
            releaseHold()
            releasePins()
            return
        end
        local pos = partPos(mob)
        if not pos then
            task.wait(0.2)
            return
        end
        local goal = farmGoal(pos, pos.Y)
        local d = (here - goal).Magnitude
        if d > 20 then
            setPhase("travel")
            -- canBring = false: KHONG keo quai, chi bay toi de aura tu giet.
            farmTween(goal, enemyName, false)
            return
        end
        setPhase("hold")
        holdAt(goal, pos.Y)
        setStatus({
            "Lv " .. lv,
            "QUET SPAWN — danh le " .. enemyName,
            string.format("con %d con  ·  gan nhat %.0f studs", live, md or 0),
            "khong bring — de quai chet ngay tai moc",
        })
        return
    end

    -- Pha "wait": cho quai spawn lai roi gom TONG.
    local left = (SCAN.killedAt + math.max(K.ScanWait or 10, 1)) - tick()
    if left > 0 then
        setPhase("idle")
        releaseHold()
        setStatus({
            "Lv " .. lv,
            "QUET SPAWN — da danh het " .. enemyName,
            string.format("cho spawn lai... %.0fs", left),
            string.format("dang thay %d con", #listEnemies(enemyName)),
        })
        task.wait(0.25)
        return
    end

    local before = spawnBook[enemyName] and #spawnBook[enemyName] or 0
    local list, fromMobs = collectAllSpawns(enemyName)
    if #list > 0 then
        spawnBook[enemyName] = list
        spawnLocked[enemyName] = true
        paintSpawnMarks(enemyName)
    end
    -- Moc spawn doi han -> cum cu khong con y nghia, gom lai tu dau.
    clusters = {}
    clusterSig = ""
    clusterIdx = 0
    clusterLocked = false
    clusterEnteredAt = 0
    clusterRadius = 0
    clusterAllow = {}
    if #list > 0 then
        ensureClusters(enemyName)
    end
    K.ScanRun = false
    SCAN.phase = "kill"
    SCAN.lastLive = -1
    scanBtn.Text = "Quet spawn point"
    setStatus({
        "Lv " .. lv,
        "QUET SPAWN xong — " .. enemyName,
        string.format("TONG moc spawn: %d   (truoc: %d)", #list, before),
        string.format("tu quai: %d   ·   %d cum", fromMobs, #clusters),
    })
    task.wait(2.5)
end

local function farmOnce()
    -- Mot vong farm = mot "khung hinh" logic: moi con quai duoc quet dung MOT lan
    -- cho tat ca cac phep do khoang cach ben duoi (near80 / near140 / clusterLive
    -- / pickClusterIndex).
    invalidateSnapshot()
    if not alive() then
        setStatus({ "Cho hoi sinh..." })
        setPhase("idle")
        releaseHold()
        releasePins()
        setNoclip(false)
        LP.CharacterAdded:Wait()
        task.wait(1)
        return
    end

    local lv = Level.Value
    local q = resolveQuest()
    if not q then
        setStatus({ "Lv " .. lv, "Khong resolve duoc quest (Quests module?)" })
        task.wait(1)
        return
    end
    if lastBookName ~= q.enemy then
        resetBook(q.enemy)
    end
    -- Aura loc muc tieu theo ten nay (K.AuraOnlyFarm): chi danh dung loai quai
    -- dang farm, khong dung player khac trong Workspace.Characters.
    K.FarmEnemy = q.enemy

    -- Nut "Quet spawn": chay quy trinh quet THAY CHO farm binh thuong.
    if K.ScanRun then
        scanStep(q.enemy, lv)
        return
    end

    local cur = currentQuest()
    if cur and cur.internal and cur.internal ~= q.name then
        setStatus({ "Lv " .. lv, "Bo quest cu: " .. tostring(cur.internal) })
        abandonQuest()
        task.wait(0.4)
        cur = currentQuest()
    end

    if not cur or not cur.enemy then
        releaseHold()
        setPhase("travel")
        local inst, pos, npcName = findNPC(q.name)
        if not pos then
            ensureSpawns(q.enemy)
            local pad = pickFarmSpawn(q.enemy, root() and root().Position)
            pos = pad and pad.pos
        end
        if not pos then
            local sample = listEnemies(q.enemy)[1]
            pos = partPos(sample)
        end
        if not pos then
            setStatus({
                "Lv " .. lv,
                "Quest: " .. q.title,
                "Dang tim NPC / spawn cua " .. q.enemy,
            })
            task.wait(0.8)
            return
        end
        setStatus({
            "Lv " .. lv,
            "Bay toi NPC  " .. tostring(npcName or q.name),
            q.title .. "  can " .. q.need .. "  " .. q.enemy,
        })
        tweenTo(pos + Vector3.new(0, 6, 0), 8)
        if (tick() - lastAccept) > 1.2 then
            lastAccept = tick()
            local _, ret = startQuest(q)
            setStatus({
                "Lv " .. lv,
                "StartQuest  " .. q.name .. " #" .. q.index,
                "remote = " .. tostring(ret),
            })
        end
        task.wait(0.45)
        return
    end

    if cur.done then
        releaseHold()
        setPhase("idle")
        setStatus({ "Lv " .. lv, cur.title, "Xong  " .. cur.have .. "/" .. cur.need, "Cho nhan thuong..." })
        task.wait(0.5)
        return
    end

    local hrp = root()
    if not hrp then
        return
    end

    ensureSpawns(cur.enemy)
    refreshSpawns(cur.enemy)
    tagNearSpawns(cur.enemy)
    watchKills(cur.enemy)

    local spawnN = #(spawnBook[cur.enemy] or {})
    local taggedN = taggedCount(cur.enemy)

    -- ============================================================
    --  CUM MOC SPAWN
    --  Thay cho co che cu (hop moc / sweep / hang doi pre-farm / be lai
    --  giua duong). Cac moc spawn duoc gom thanh tung CUM, moi cum co MOT
    --  tam. Bay THANG toi tam roi bring quai cua DUNG cac moc thuoc cum do
    --  ve tam. Xong cum nay moi di cum khac -> khong con bay qua bay lai.
    -- ============================================================
    if K.UseClusters then
        ensureClusters(cur.enemy)

        if #clusters == 0 then
            releaseHold()
            setPhase("idle")
            -- Khong co moc spawn nao (map khong co _WorldOrigin/EnemySpawns).
            -- Van phai farm duoc: lay quai DANG SONG gan nhat lam dich, y nhu
            -- co che cu. Khong co quai cung loai thi moi thu FallbackAny.
            local mob = nearestEnemy(cur.enemy, hrp.Position)
            if not mob and K.FallbackAny then
                mob = nearestAnyEnemy(hrp.Position)
            end
            local home = mob and (homeOf(mob, cur.enemy) or partPos(mob))
            if home then
                local goal = farmGoal(home, home.Y)
                local dist = (hrp.Position - goal).Magnitude
                if dist > 8 then
                    setPhase("travel")
                    commitPad(home, cur.enemy)
                    setStatus({
                        "Lv " .. lv,
                        cur.title,
                        "Khong co moc spawn — bay toi quai gan nhat",
                        "chua bring  ·  vao " .. tostring(K.BringStartDist) .. " studs moi bring",
                    })
                    farmTween(goal, cur.enemy, true)
                    return
                end
                setPhase("hold")
                holdAt(goal, home.Y)
                setBringJob(cur.enemy, home, home.Y)
                local pulled = bringAround(home, cur.enemy, home.Y)
                setStatus({
                    "Lv " .. lv,
                    cur.title,
                    "Quai gan nhat  " .. mob.Name,
                    "bring " .. tostring(pulled) .. "  (ban tu danh)",
                })
                return
            end
            setStatus({
                "Lv " .. lv,
                cur.title,
                cur.have .. "/" .. cur.need .. "  " .. cur.enemy,
                "Dang cho spawn  (chua co moc)",
            })
            task.wait(0.35)
            return
        end

        -- Cam cum CHI khi chua co cum nao. Da cam roi thi giu nguyen cho toi
        -- khi xong cum — doi muc tieu giua duong chinh la thu gay ra canh
        -- bring bi keo tum lum.
        if not clusterLocked or clusterIdx < 1 or clusterIdx > #clusters then
            -- CUA CHAN 140 ap dung CA cho lan cam cum: dang co quai trong 140
            -- studs quanh nguoi choi thi KHONG duoc bay di chon cum khac — o
            -- lai giet not (bring "lan ran") roi moi di.
            local guardR = K.SwitchMinDist or 140
            if liveNear(cur.enemy, hrp.Position, guardR) > 0 then
                local hereY = hrp.Position.Y
                local here = farmGoal(hrp.Position, hereY)
                setPhase("hold")
                holdAt(here, hereY)
                setBringJob(cur.enemy, here, hereY)
                local pulled = bringAround(here, cur.enemy, hereY)
                setStatus({
                    "Lv " .. lv,
                    cur.title,
                    string.format("Quai <%.0f studs — giet not truoc", guardR),
                    "bring " .. tostring(pulled) .. "   " .. cur.have .. "/" .. cur.need,
                })
                return
            end
            local ci = pickClusterIndex(cur.enemy, hrp.Position)
            if ci >= 1 then
                setCluster(ci, cur.enemy)
            end
        end

        local cl = clusters[clusterIdx]
        if not cl then
            clusterLocked = false
            task.wait(0.2)
            return
        end

        local goal = farmGoal(cl.center, cl.center.Y)
        if (hrp.Position - goal).Magnitude > 8 then
            -- Bay THANG toi tam cum. Khong bring, khong be lai giua duong.
            setPhase("travel")
            commitPad(cl.center, cur.enemy)
            setStatus({
                "Lv " .. lv,
                cur.title,
                string.format("Bay toi tam cum  %d/%d", clusterIdx, #clusters),
                "gom " .. #cl.pads .. " moc  ·  r" .. string.format("%.0f", cl.maxDist),
                cur.have .. "/" .. cur.need .. "  " .. cur.enemy,
            })
            farmTween(goal, cur.enemy, true)
            return
        end

        -- Da toi tam cum: dung yen tai tam va bring quai cua DUNG cum nay ve.
        if clusterEnteredAt <= 0 then
            clusterEnteredAt = tick()
        end
        setPhase("hold")
        holdAt(goal, cl.center.Y)
        setBringJob(cur.enemy, cl.center, cl.center.Y)
        local pulled = bringAround(cl.center, cur.enemy, cl.center.Y)

        local liveHere = clusterLive(cl, cur.enemy)
        local dwell = tick() - clusterEnteredAt
        local stuck = (tick() - lastKillAt) >= K.StallSeconds
        -- Quai quanh tam theo 3 ban kinh (xem K.SwitchCheckDist / SwitchMinDist)
        local near80 = liveNear(cur.enemy, goal, K.SwitchCheckDist or 80)
        local near140 = liveNear(cur.enemy, goal, K.SwitchMinDist or 140)

        setStatus({
            "Lv " .. lv,
            cur.title,
            string.format("Tam cum %d/%d   %d moc   r%.0f",
                clusterIdx, #clusters, #cl.pads, cl.maxDist),
            string.format("cum %d  ·  <80: %d  ·  <140: %d", liveHere, near80, near140),
            "bring " .. tostring(pulled) .. "   " .. cur.have .. "/" .. cur.need,
        })

        -- LUAT DOI CUM (dung dung 3 ban kinh):
        --  (a) sau moi kill: khong con quai trong 80 studs  -> XET doi cum
        --  (b) bi ket: khong giet duoc con nao trong StallSeconds
        -- CUA CHAN CUNG: con quai trong 140 studs thi KHONG doi, o lai giet.
        -- `advanceCluster` tu kiem tra lai cua 140 + do tre K.SwitchDelay.
        --
        -- MAC DINH KHONG CHO: K.ClusterDwell = 0 va K.SwitchDelay = 0, nen hai so
        -- hang nay luon dung -> `wantSwitch` rut gon thanh `stuck or near80 == 0`.
        -- Giu lai cong thuc de neu nguoi dung bat lai do tre thi van chay dung.
        -- `advanceCluster` van la noi quyet dinh cuoi cung (cua 140).
        local wantSwitch = stuck
            or (near80 == 0 and dwell >= K.ClusterDwell
                and (tick() - lastKillAt) >= (K.SwitchDelay or 1))
        if wantSwitch and near140 == 0 then
            -- CHI cap nhat `lastKillAt` khi THUC SU doi duoc cum. Neu cap nhat vo
            -- dieu kien thi moi frame `lastKillAt` lai = tick() -> do tre
            -- SwitchDelay khong bao gio het -> khong bao gio doi cum duoc nua.
            if advanceCluster(cur.enemy) then
                lastKillAt = tick()
            end
        end
        return
    end

    -- ============================================================
    --  CHE DO CU (K.UseClusters = false): moi moc spawn = 1 cum rieng.
    -- ============================================================
    local pad = pickFarmSpawn(cur.enemy, hrp.Position)
    local mob = nearestEnemy(cur.enemy, hrp.Position)
    local anchor, lockY
    if mob then
        local home = homeOf(mob, cur.enemy) or partPos(mob)
        if home then
            anchor, lockY = home, home.Y
        end
    end
    if not anchor and pad then
        anchor, lockY = pad.pos, pad.pos.Y
    end
    if not anchor or not lockY then
        releaseHold()
        setPhase("idle")
        setStatus({
            "Lv " .. lv,
            cur.title,
            cur.have .. "/" .. cur.need .. "  " .. cur.enemy,
            "Dang cho spawn  (" .. tostring(spawnN) .. " moc)",
        })
        task.wait(0.35)
        return
    end

    commitPad(anchor, cur.enemy)
    local goal = farmGoal(anchor, lockY)
    if (hrp.Position - goal).Magnitude > 8 then
        setPhase("travel")
        setStatus({
            "Lv " .. lv,
            "Bay toi moc  " .. cur.enemy,
            cur.have .. "/" .. cur.need,
            "chua bring  ·  vao " .. tostring(K.BringStartDist) .. " studs moi bring",
        })
        farmTween(goal, cur.enemy, true)
        return
    end
    setPhase("hold")
    holdAt(goal, lockY)
    setBringJob(cur.enemy, anchor, lockY)
    local pulled = bringAround(anchor, cur.enemy, lockY)
    setStatus({
        "Lv " .. lv,
        cur.title,
        cur.enemy .. "   " .. cur.have .. "/" .. cur.need,
        "spawn " .. spawnN .. "  tag " .. taggedN .. "  bring " .. tostring(pulled),
        "Y khoa " .. string.format("%.0f", lockY) .. "  r" .. K.SpawnBringRadius .. "  (ban tu danh)",
    })
end

----------------------------------------------------------------
--  ════════════════════════════════════════════════════════════
--     MAP OPTIMIZER  — dọn map để giảm CPU / RAM / VRAM
--  ════════════════════════════════════════════════════════════
----------------------------------------------------------------
-- Cac service hay dung: khai bao local de het "Unknown global".
-- `Workspace` la global cua Roblox, nhung `Lighting` KHONG phai global —
-- phai lay qua GetService, neu khong moi lenh Lighting.* se loi am tham.
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local Opt = {}
Opt.stats = {
    parts = 0, decals = 0, fx = 0, lights = 0, gui = 0,
    sounds = 0, frozen = 0, removed = 0, hard = 0,
    meshes = 0, unions = 0, joints = 0,
}

-- Trang thai BOOST (GUI doc de hien thi, khong tham gia quyet dinh gi).
--   on     : cong tac nguoi dung (nut "Boost FPS")
--   runs   : so luot boost da chay
--   ms     : luot gan nhat ton bao nhieu ms
--   lastAt : thoi diem luot gan nhat
--   dirty  : Workspace vua co con moi -> can quet lai som
Opt.on = true
Opt.runs = 0
Opt.ms = 0
Opt.lastAt = 0
Opt.dirty = false

-- vật thể không được đụng vào
--
-- [NGAN SACH LOCAL] Lua chi cho 200 bien local moi function, ma ca main chunk
-- la MOT function -> moi `local` o day an mot slot. `Workspace` / `Lighting` /
-- `Opt` o tren phai nam NGOAI khoi `do` nay vi chung con dung ve sau; con toan
-- bo helper duoi day chi song trong khoi nay, nen boc `do ... end` lai tra ve
-- ~20 slot. Xem _locals.py de do lai ngan sach.
do
-- CACHE CHO MOT LAN QUET.
--
-- Truoc day `isProtected` goi `LP:FindFirstChild("PlayerGui")` va
-- `Workspace:FindFirstChild("KeelSpawnMarks")` cho TUNG instance, va `insideEnemies`
-- goi `workspace:FindFirstChild("Enemies") or workspace:FindFirstChild("Enemy")`
-- cung cho tung instance. Voi map Blox Fruits (hang nghin instance) x 4 luot duyet,
-- do la hang chuc nghin phep FindFirstChild — ton hang tram ms ngay luc load, dung
-- luc nguoi dung cho "boost FPS". Nay tra cuu MOT lan roi dung lai.
--
-- `Workspace` / `Lighting` / `Opt` nam NGOAI khoi `do` nay (con dung ve sau).
local OCTX = { playerGui = nil, marks = nil, enemies = nil }
local function optCtx()
    OCTX.playerGui = LP:FindFirstChild("PlayerGui")
    OCTX.marks = Workspace:FindFirstChild("KeelSpawnMarks")
    OCTX.enemies = Workspace:FindFirstChild("Enemies")
        or Workspace:FindFirstChild("Enemy")
    return OCTX
end

local function isProtected(inst)
    -- Moi thu trong PlayerGui deu duoc giu (GUI cua Keel lan UI cua game).
    local pg = OCTX.playerGui
    if pg and inst:IsDescendantOf(pg) then
        return true
    end
    local mf = OCTX.marks
    if mf and inst:IsDescendantOf(mf) then
        return true
    end
    return false
end

local function inCharacter(inst)
    local c = LP.Character
    if not c then return false end
    return inst:IsDescendantOf(c)
end

local function insideEnemies(inst)
    local f = OCTX.enemies
    if not f then return false end
    return inst:IsDescendantOf(f)
end

-- whitelist tổng: những gì optimizer KHÔNG được xoá / sửa
local function mustKeep(inst)
    -- Highlight cua chinh script (danh dau quai da bring). Phai kiem tra TRUOC
    -- moi thu khac: `Highlight` nam trong REMOVE_CLASSES, va quai thi nam trong
    -- folder Enemies (khong duoc bao ve vi K.KeepEnemyVisuals = false) -> khong
    -- chan o day thi optimizer se xoa sach nhan xanh ngay sau khi dan.
    if inst.Name == "KeelTag" then return true end
    if inCharacter(inst) then return true end
    if insideEnemies(inst) and K.KeepEnemyVisuals then return true end
    if isProtected(inst) then return true end
    -- folder chứa NPC / quest / spawn
    local n = inst.Name
    if n == "NPCs" or n == "Enemies" or n == "Enemy" or n == "_WorldOrigin"
        or n == "EnemySpawns" or n == "EnemyRegions" then
        return true
    end
    return false
end

-- DA BO `GROUND_KEYWORDS` + `isGroundLike()`.
-- Chung chi ton tai de phuc vu buoc "dong bang vat ly" (Anchored + ep CanCollide)
-- vua bi xoa. Giu lai thi moi part lai ton ~40 lan `string.find` vo ich.

-- Vung quanh diem spawn quai: KHONG duoc anchor / tat collision.
--
-- BAN CU dung `inst:GetAncestors()` — cap phat ca mot MANG MOI cho tung instance,
-- va ham nay duoc goi cho tung descendant cua Workspace. Nay di nguoc len cay bang
-- tay (khong cap phat) va thoat som sau 12 buoc.
local function inSpawnZone(inst)
    if insideEnemies(inst) then return true end
    local n = inst.Name
    if n == "Enemies" or n == "Enemy" or n == "EnemySpawns"
        or n == "EnemyRegions" or n == "NPCs" or n == "_WorldOrigin" then
        return true
    end
    local p = inst.Parent
    local hops = 0
    while p and p ~= Workspace and hops < 12 do
        local an = p.Name
        if an == "Enemies" or an == "Enemy" or an == "EnemySpawns"
            or an == "EnemyRegions" or an == "NPCs" then
            return true
        end
        p = p.Parent
        hops += 1
    end
    return false
end

local REMOVE_CLASSES = {
    -- texture / decal / surface

    Decal = true, Texture = true, SurfaceAppearance = true,
    -- mesh data (giu MeshPart neu OPT nhe; ban manh thi xoa ca mesh con)
    SpecialMesh = true, BlockMesh = true, CylinderMesh = true, FileMesh = true,
    -- FX
    ParticleEmitter = true, Beam = true, Trail = true, Fire = true,
    Smoke = true, Sparkles = true, Explosion = true,
    -- lights
    PointLight = true, SpotLight = true, SurfaceLight = true,
    -- post fx
    BlurEffect = true, BloomEffect = true, DepthOfFieldEffect = true,
    SunRaysEffect = true, ColorCorrectionEffect = true,
    -- gui phu
    SurfaceGui = true, BillboardGui = true,
    -- overlay / hieu ung chon: moi cai deu ton mot luot ve rieng
    Highlight = true, SelectionBox = true, SelectionSphere = true,
    ForceField = true,
    -- sound effect
    EqualizerSoundEffect = true, ReverbSoundEffect = true,
    DistortionSoundEffect = true, PitchShiftSoundEffect = true,
    TremoloSoundEffect = true, ChorusSoundEffect = true, CompressorSoundEffect = true,
}

-- Class "nang" chi xoa khi StrongOptimize.
-- CANH BAO: KHONG duoc xoa Motor6D / WeldConstraint / RigidConstraint / Align* /
-- LinearVelocity. Do la cac joint giu NPC, quai va prop dinh vao dao/thuyen.
-- Xoa chung => NPC & quai roi het xuong vuc. Da bo hoan toan khoi danh sach nay.
local REMOVE_CLASSES_HARD = {
    -- CSG union: render + collision rat nang, doi sang Part la giam manh
    UnionOperation = true, IntersectOperation = true, NegateOperation = true,
    -- skinning / rig phu (NPC trang tri, khong phai quai)
    Bone = true, Accessory = true, Shirt = true, Pants = true, BodyColors = true,
    -- chat / trang tri
    TextChatCommand = true,
}

-- Joint/constraint TUYET DOI khong duoc xoa (giu rig NPC + quai + prop).
local KEEP_JOINTS = {
    Motor6D = true, Weld = true, WeldConstraint = true, RigidConstraint = true,
    Snap = true, ManualWeld = true, Rotate = true, RotateP = true, RotateV = true,
    NoCollisionConstraint = true, AlignOrientation = true, AlignPosition = true,
    AngularVelocity = true, LinearVelocity = true, HingeConstraint = true,
    BallSocketConstraint = true, RopeConstraint = true, RodConstraint = true,
    SpringConstraint = true, UniversalConstraint = true, PlaneConstraint = true,
    Attachment = true,
}

-- FX/anh huong nen: doi sang che do sieu nhe thay vi xoa (giu hinh dang map)
local function flattenFX(inst)
    if inst:IsA("ParticleEmitter") then
        pcall(function()
            inst.Rate = 0
            inst.Enabled = false
            inst.Lifetime = NumberRange.new(0)
        end)
    elseif inst:IsA("Beam") or inst:IsA("Trail") then
        pcall(function() inst.Enabled = false end)
    elseif inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles") then
        pcall(function()
            inst.Enabled = false
            inst.Transparency = 1
        end)
    end
end

-- DON DEP + LAM PHANG: MOT luot duyet duy nhat.
--
-- BAN CU duyet `Workspace:GetDescendants()` BON lan (nukeFX, flattenColors,
-- flattenMeshes, freezePhysics). Moi lan tra ve mot mang khong lo, va moi phan tu
-- lai goi mustKeep/inSpawnZone (lai FindFirstChild). Gop lai con MOT lan duyet:
-- nhanh khoang 4x, va do dung la mot phan thoi gian nguoi dung cho luc load script.
--
-- Thu tu trong vong lap PHAI giu dung nhu ban cu: xu ly FX / class nang TRUOC, roi
-- moi den phan BasePart. Ly do: mot UnionOperation co the bi xoa ngay o buoc 1
-- (khi StrongOptimize); neu van di tiep xuong buoc 2 thi se ghi thuoc tinh len mot
-- instance da bi huy.
local function sweepWorld()
    optCtx()
    for _, d in ipairs(Workspace:GetDescendants()) do
        -- ---- 1) FX / class nang: xoa hoac lam phang ----
        local removed = false
        if not mustKeep(d) then
            local cn = d.ClassName
            -- KHONG bao gio xoa joint/constraint: giu rig NPC, quai va prop dinh vao dao.
            -- Xoa chung => moi thu roi xuong vuc.
            if KEEP_JOINTS[cn] then
                -- bo qua hoan toan
            elseif inSpawnZone(d) then
                -- khong xoa gi trong vung spawn quai / NPC
            else
                local hard = REMOVE_CLASSES_HARD[cn]
                if REMOVE_CLASSES[cn] or (hard and K.StrongOptimize) then
                    if cn == "Decal" then Opt.stats.decals += 1
                    elseif cn == "ParticleEmitter" or cn == "Beam"
                        or cn == "Trail" then Opt.stats.fx += 1
                    elseif cn == "PointLight" or cn == "SpotLight"
                        or cn == "SurfaceLight" then Opt.stats.lights += 1
                    elseif cn == "SurfaceGui" or cn == "BillboardGui" then Opt.stats.gui += 1
                    elseif hard then Opt.stats.hard += 1
                    else Opt.stats.removed += 1 end
                    pcall(function() d:Destroy() end)
                    removed = true
                elseif K.StrongOptimize then
                    -- khong xoa duoc -> lam phang thay the
                    flattenFX(d)
                end
            end
        end

        if not removed and d:IsA("BasePart") then
            -- ---- 2) Lam phang moi BasePart ngoai nhan vat ----
            -- (ban cu: flattenColors — chi chan `inCharacter`, KHONG chan mustKeep)
            if not inCharacter(d) then
                Opt.stats.parts += 1
                pcall(function()
                    d.CastShadow = false
                    d.Reflectance = 0
                    d.Material = Enum.Material.SmoothPlastic
                end)
                -- KHONG doi CollisionGroup: co the go part khoi group giu quai tren san
                --
                -- KHONG `d.Locked = true`: `Locked` chi co tac dung trong Studio
                -- (chon / keo part), khong anh huong runtime -> vo dung o day.

                -- ---- 3) DA BO: dong bang vat ly (Anchored + ep CanCollide) ----
                -- Ban cu anchor moi part tinh roi EP `CanCollide = true` len no.
                -- Do chinh la thu lam KET NGUOI CHOI: mot part trang tri von di
                -- xuyen qua duoc, bi ep thanh dac + dung yen ngay tai cho nguoi
                -- dung dang dung -> ket cung, khong nhich duoc. Quai cung bi ket
                -- y het, nen ca map trong nhu dung hinh.
                --
                -- Va no khong giup gi cho FPS: `settings().Physics.AllowSleep`
                -- (da bat trong tuneWorld) moi la co che dung de bao Roblox cho
                -- part tinh ngu di. Anchor thu cong chi them rui ro.
                --
                -- Bo luon `isGroundLike()` theo: no chi phuc vu buoc nay, ma moi
                -- lan goi la ~40 lan `string.find` tren TEN part. Voi map hang
                -- tram nghin part thi do la mot trong nhung thu dat nhat trong
                -- ca luot quet.
            end

            -- ---- 4) Mesh: giu lai nhung ha chi tiet render ----
            -- (ban cu: flattenMeshes — chan bang `mustKeep`, khac buoc 2)
            if not mustKeep(d) then
                if d:IsA("MeshPart") then
                    pcall(function()
                        d.TextureID = ""
                        d.CastShadow = false
                        d.Reflectance = 0
                        d.Material = Enum.Material.SmoothPlastic
                        -- KHONG tat CanCollide: mesh thuong la nen/dao/da.
                        -- Tat collision o day lam quai spawn rot xuyen san.
                        -- (KHONG dat `Locked = true`: chi co tac dung trong Studio.)
                    end)
                    Opt.stats.meshes += 1
                elseif d:IsA("UnionOperation") and not K.StrongOptimize then
                    -- neu khong xoa duoc union, it nhat ha chi tiet render
                    pcall(function()
                        d.CastShadow = false
                        d.Reflectance = 0
                        d.Material = Enum.Material.SmoothPlastic
                    end)
                    Opt.stats.unions += 1
                end
            end
        end
    end
end

local function tuneLighting()
    pcall(function()
        Lighting.GlobalShadows = false
        Lighting.ShadowSoftness = 0
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
        Lighting.Outlines = false
        Lighting.Ambient = Color3.fromRGB(140, 140, 140)
        Lighting.Brightness = 1
        -- đưa về Technology thấp nhất có thể
        Lighting.Technology = Enum.Technology.Compatibility
    end)
    for _, d in ipairs(Lighting:GetChildren()) do
        if d:IsA("PostEffect") then
            pcall(function() d:Destroy() end)
        elseif d:IsA("Atmosphere") then
            pcall(function()
                d.Density = 0
                d.Haze = 0
                d.Glare = 0
            end)
        elseif d:IsA("Clouds") then
            pcall(function() d:Destroy() end)
        elseif d:IsA("Sky") then
            pcall(function()
                d.SkyboxBk = ""; d.SkyboxDn = ""; d.SkyboxFt = ""
                d.SkyboxLf = ""; d.SkyboxRt = ""; d.SkyboxUp = ""
                d.SunAngularSize = 0; d.MoonAngularSize = 0
                d.StarCount = 0
            end)
        end
    end
end

local function tuneTerrain()
    if not K.KillTerrainDeco then return end
    pcall(function()
        local t = Workspace:FindFirstChildOfClass("Terrain")
        if t then
            t.Decoration = false
            t.WaterWaveSize = 0
            t.WaterWaveSpeed = 0
            t.WaterReflectance = 0
            t.WaterTransparency = 1
        end
    end)
end

local function tuneSounds()
    if not K.StripSounds then return end
    -- `inCharacter`/`insideEnemies` doc tu OCTX; tu nap lai cho chac (Opt.run goi
    -- sweepWorld truoc nen binh thuong da co, nhung ham nay phai dung mot minh duoc).
    optCtx()
    -- BAN CU quet `game:GetDescendants()` — TOAN BO DataModel, ke ca PlayerGui,
    -- ReplicatedStorage, Players... dat vo ich va RAT nang. Am thanh 3D (thu
    -- gay lag that su, hang tram cai) nam trong Workspace; nhac nen nam trong
    -- SoundService. Quet hai cho do la du, va nhe hon nhieu.
    local roots = { Workspace, game:GetService("SoundService") }
    for _, root in ipairs(roots) do
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("Sound") then
                local keep = inCharacter(d)
                if not keep and insideEnemies(d) then keep = true end
                if not keep then
                    pcall(function() d:Destroy() end)
                    Opt.stats.sounds += 1
                end
            end
        end
    end
end

local function tuneQuality()
    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)
    pcall(function()
        -- giam streaming neu game co bat
        if Workspace.StreamingEnabled then
            Workspace.StreamingTargetRadius = math.clamp(Workspace.StreamingTargetRadius or 512, 256, 384)
        end
    end)
    pcall(function()
        -- ha tam nhin suong mu de khong phai render xa
        Lighting.FogEnd = 420
        Lighting.FogStart = 180
    end)
    pcall(function()
        -- Ep alpha ve 0/1 (bo trong suot mot phan). Roblox phai sort + tron tung
        -- part trong suot moi frame; day la mot trong nhung thu ton GPU nhat tren
        -- map nhieu cay coi / hieu ung. Doi hinh dang hoi "cung" nhung FPS len ro.
        settings().Rendering.PreferredTransparency = Enum.PreferredTransparency.On
    end)
end

-- Mo khoa FPS: nhieu executor mac dinh khoa o 60. Day la cach tang FPS truc tiep
-- nhat — moi thu khac chi giam tai, con cai nay bo tran.
--
-- CO GIAN CACH: `tuneWorld` gio nam trong `Opt.settings()`, tuc duoc goi moi 0.5s
-- trong luc ramp. Mot so executor tao lai bo gioi han frame moi lan `setfpscap`,
-- va goi no 2 lan moi 0.5s thi chinh no gay giat. 30 giay mot lan la du.
local capAt = 0
local function unlockFps()
    local now = tick()
    if now - capAt < 30 then
        return
    end
    capAt = now
    pcall(function() setfpscap(9999) end)
    pcall(function() setfpscap(240) end)
end

-- Tat cac he thong vat ly / render cap world khong can cho farm
local function tuneWorld()
    pcall(function()
        -- KHONG ha FallenPartsDestroyHeight xuong -10000: quai/NPC rot se khong duoc
        -- don, cu roi mai va ton dong gay lag. De mac dinh (~-500) cho Roblox tu xoa.
        Workspace.FallenPartsDestroyHeight = -500
    end)
    -- KHONG dung PhysicsService:SetMaxCollisionGroups(1): map Blox Fruits dung
    -- collision group de NPC/quai dung tren dao & san. Ep ve 1 group lam mat
    -- quan he va quai rot xuyen san.
    pcall(function()
        -- tat InterpolationThrottling / ha tick vat ly xuong thap nhat
        settings().Physics.PhysicsEnvironmentalThrottle =
            Enum.EnviromentalPhysicsThrottle.Disabled
        settings().Physics.AllowSleep = true
    end)
    pcall(function()
        -- giam chat luong texture streaming
        settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01
    end)
    pcall(function()
        settings().Rendering.EagerBulkExecution = true
    end)
    pcall(function()
        -- Buoc vat ly THICH UNG: Roblox tu ha nhip mo phong cho vung on dinh
        -- (da dong bang o buoc 3) thay vi chay co dinh 240Hz. Map tinh => loi lon.
        Workspace.PhysicsSteppingMethod = Enum.PhysicsSteppingMethod.Adaptive
    end)
    pcall(function()
        -- Bo gio toan cau: moi vung co gio deu phai tinh them luc moi frame.
        Workspace.GlobalWind = Vector3.zero
    end)
    unlockFps()
end

-- ================================================================
-- HAI MUC DO, TACH HAN RA — day la diem sua quan trong nhat.
-- ================================================================
-- Ban truoc gop het vao `Opt.run`, nen vong lap "ramp" (0.5s mot lan trong 20
-- giay dau) da goi CA `sweepWorld()` — tuc 40 lan `Workspace:GetDescendants()`
-- tren map hang tram nghin part, kem theo `tuneSounds()` quet ca `game`. Ket qua:
-- CPU kin, client khong kip gui input, NGUOI DUNG DUNG IM KHONG DI CHUYEN DUOC,
-- va ca map trong nhu dung hinh. Boost FPS ma thanh treo may.
--
-- Gio tach ro:
--   * `Opt.sweep()`    — DAT.  Duyet cay Workspace. Chi chay khi that su can.
--   * `Opt.settings()` — RE.   Vai phep gan thuoc tinh toan cuc, KHONG duyet cay
--                              nao. Chay lien tuc cung khong sao. Day moi la thu
--                              nen lap lai trong luc ramp (game tu ghi de
--                              Lighting / chat luong render moi khi respawn).
--
-- KHONG con phu thuoc `K.Enabled`: toi uu map la viec cua phan cung, khong phai
-- cua tinh nang farm — truoc day tat farm la mat sach boost.

-- DAT: quet cay Workspace mot lan.
function Opt.sweep()
    if not K.Optimize or not Opt.on then return end
    if not Workspace then return end
    -- MOT luot duyet duy nhat (truoc day la 4 luot: nukeFX + flattenColors +
    -- flattenMeshes + freezePhysics). Xem `sweepWorld`.
    sweepWorld()
    -- `tuneSounds` cung la mot luot duyet cay -> xep vao nhom DAT.
    tuneSounds()
end

-- RE: cau hinh toan cuc. Khong duyet cay, chi vai phep gan thuoc tinh.
function Opt.settings()
    if not K.Optimize or not Opt.on then return end
    if not Workspace then return end
    tuneLighting()   -- Lighting:GetChildren() — vai chuc instance
    tuneTerrain()    -- mot instance Terrain
    tuneQuality()    -- vai phep gan `settings()`
    tuneWorld()      -- vai phep gan `settings()` / Workspace
end

-- Giu lai cho tuong thich: mot luot day du.
function Opt.run(deep)
    Opt.sweep()
    if deep then
        Opt.settings()
    end
end

-- CAU NOI VOI GUI.
--
-- Bang GUI duoc dung TRUOC phan nay trong file, nen no khong the tham chieu
-- `Opt` truc tiep: `Opt` la local khai bao SAU do, tu GUI nhin vao se thanh
-- global nil -> "attempt to index nil". Vi vay GUI chi doc/ghi qua bang `K`
-- (K la `getgenv().Keel`, co tu dau script):
--     K.Optimize / K.StrongOptimize / K.BoostRamp  -> GUI GHI, optimizer DOC
--     K.BoostInfo                                  -> optimizer GHI, GUI DOC
--     K.BoostForce                                 -> GUI tang len de xin boost ngay
function Opt.publish()
    local info = K.BoostInfo
    if not info then
        info = {}
        K.BoostInfo = info
    end
    info.on = Opt.on and K.Optimize and true or false
    info.runs = Opt.runs
    info.ms = Opt.ms
    info.parts = Opt.stats.parts
    info.removed = Opt.stats.removed
end

-- Chay mot luot VA do thoi gian. Tra ve so ms, hoac nil neu boost dang tat / loi.
-- Dung `pcall` ben trong de mot loi cua Roblox (thuoc tinh khong cho ghi) khong
-- giet vong lap boost — truoc day `pcall` nam o noi goi nen cung tac dung, nhung
-- gio con phai giu duoc `Opt.ms`/`Opt.lastAt` cho GUI.
function Opt.boost(deep)
    if not K.Optimize or not Opt.on then
        Opt.publish()
        return nil
    end
    local t0 = os.clock()
    local ok, err = pcall(Opt.run, deep)
    if not ok then
        print("[Keel/OPT] loi:", err)
        Opt.publish()
        return nil
    end
    Opt.runs += 1
    Opt.ms = (os.clock() - t0) * 1000
    Opt.lastAt = tick()
    Opt.dirty = false
    Opt.publish()
    return Opt.ms
end

function Opt.print()
    print(string.format(
        "[Keel/OPT] parts=%d mesh=%d union=%d decal=%d fx=%d light=%d gui=%d sound=%d frozen=%d hard=%d removed=%d",
        Opt.stats.parts, Opt.stats.meshes, Opt.stats.unions, Opt.stats.decals,
        Opt.stats.fx, Opt.stats.lights, Opt.stats.gui, Opt.stats.sounds,
        Opt.stats.frozen, Opt.stats.hard, Opt.stats.removed))
    print(string.format("[Keel/OPT] boost: %s  luot=%d  luot cuoi=%.1fms",
        Opt.on and "BAT" or "TAT", Opt.runs, Opt.ms))
end
end   -- [NGAN SACH LOCAL] dong khoi `do` cua MAP OPTIMIZER (tra ~20 slot)

----------------------------------------------------------------
--  ════════════════════════════════════════════════════════════
--    AUTO ATTACK  — gộp từ autoatacck.luau
--  ════════════════════════════════════════════════════════════
----------------------------------------------------------------
local ATK = {}
ATK.Rate = K.AttackRate
ATK.Range = K.AttackRange
-- BAT BUOC: 2 vong lap duoi day la `while ATK.Running do`. Neu thieu dong nay thi
-- ATK.Running = nil -> ca FastCore lan CombatPass KHONG BAO GIO CHAY (chi con
-- duong HacExecute gan Heartbeat). Aura se "bat" ma khong danh gi ca.
ATK.Running = true

-- Loc muc tieu cho aura. K.AuraOnlyFarm = true => CHI danh dung loai quai dang
-- farm (tranh dung player khac trong Workspace.Characters). Mac dinh FALSE:
-- danh CA NGUOI CHOI LAN QUAI, y nhu nguoi dung yeu cau.
-- LUU Y: aura KHONG phu thuoc K.Enabled — bat aura la danh ca khi farm dang OFF.
local function auraHit(mob)
    if K.AuraOnlyFarm and K.FarmEnemy and K.FarmEnemy ~= "" then
        return mob.Name == K.FarmEnemy
    end
    return true
end

local X_Enemies = Workspace:FindFirstChild("Enemies")
local X_Chars = Workspace:FindFirstChild("Characters")
local X_Modules = waitChild(ReplicatedStorage, "Modules", 10)
local X_Net = X_Modules and waitChild(X_Modules, "Net", 8)

local REMOTE_TARGET, REMOTE_ID

local function hacInit()
    if not X_Net then return end
    local listA = {
        ReplicatedStorage:FindFirstChild("Util"),
        ReplicatedStorage:FindFirstChild("Common"),
        ReplicatedStorage:FindFirstChild("Remotes"),
        ReplicatedStorage:FindFirstChild("Assets"),
        ReplicatedStorage:FindFirstChild("FX"),
    }
    for _, c in next, listA do
        if c then
            for _, n in next, c:GetChildren() do
                if n:IsA("RemoteEvent") and n:GetAttribute("Id") then
                    REMOTE_TARGET = n
                    REMOTE_ID = n:GetAttribute("Id")
                end
            end
            c.ChildAdded:Connect(function(n)
                if n:IsA("RemoteEvent") and n:GetAttribute("Id") then
                    REMOTE_TARGET = n
                    REMOTE_ID = n:GetAttribute("Id")
                end
            end)
        end
    end
end
hacInit()

-- Ban kinh danh, tra ve BINH PHUONG de so sanh khoang cach khong can sqrt.
-- Doc `K.AttackRange` truc tiep thay vi dung `ATK.Range`: `ATK.Range` la anh
-- chup luc load, nen chinh "Tam aura" trong bang Settings truoc day KHONG co
-- tac dung gi (stepper ghi vao K.AttackRange, con vong lap doc ATK.Range cu).
local function auraR2()
    local r = K.AttackRange or ATK.Range or 60
    return r * r
end

local function scanMobs(ch, folder)
    if not folder then return {} end
    local p = ch:GetPivot().Position
    local t = {}
    local r2 = auraR2()
    for _, m in ipairs(folder:GetChildren()) do
        local h1 = m:FindFirstChild("Humanoid")
        local h2 = m:FindFirstChild("HumanoidRootPart")
        if h1 and h2 and h1.Health > 0 and auraHit(m) then
            local dx = h2.Position.X - p.X
            local dy = h2.Position.Y - p.Y
            local dz = h2.Position.Z - p.Z
            if (dx * dx + dy * dy + dz * dz) <= r2 then
                t[#t + 1] = m
            end
        end
    end
    return t
end

local function headExtract(list)
    local out = {}
    for i = 1, #list do
        local v = list[i]
        local h = v:FindFirstChild("Head") or v.PrimaryPart
        if h then out[#out + 1] = { v, h } end
    end
    return out
end

function ATK.FastCore()
    local c = LP.Character
    if not c then return end
    local tool = c:FindFirstChildOfClass("Tool")
    if not tool then return end
    if not X_Net then return end
    local A = X_Net["RE/RegisterAttack"]
    local B = X_Net["RE/RegisterHit"]
    if not A or not B then return end

    local mobs = {}
    for _, m in ipairs(scanMobs(c, X_Enemies)) do mobs[#mobs + 1] = m end
    for _, m in ipairs(scanMobs(c, X_Chars)) do mobs[#mobs + 1] = m end
    if #mobs < 1 then return end

    local parts = headExtract(mobs)
    if #parts < 1 then return end

    A:FireServer(K.AttackRate or ATK.Rate)
    B:FireServer(parts[1][2], parts)
end

function ATK.HacExecute()
    local ch = LP.Character
    if not ch then return end
    local HRP = ch:FindFirstChild("HumanoidRootPart")
    if not HRP then return end
    if not X_Net then return end

    local gather = {}
    local r2 = auraR2()
    local hx, hy, hz = HRP.Position.X, HRP.Position.Y, HRP.Position.Z
    local function Q(folder)
        if not folder then return end
        for _, mob in ipairs(folder:GetChildren()) do
            local hm = mob:FindFirstChild("Humanoid")
            local hr = mob:FindFirstChild("HumanoidRootPart")
            if hm and hr and hm.Health > 0 and mob ~= ch and auraHit(mob) then
                local dx = hr.Position.X - hx
                local dy = hr.Position.Y - hy
                local dz = hr.Position.Z - hz
                if (dx * dx + dy * dy + dz * dz) <= r2 then
                    for _, k in ipairs(mob:GetChildren()) do
                        if k:IsA("BasePart") then
                            gather[#gather + 1] = { mob, k }
                        end
                    end
                end
            end
        end
    end
    Q(X_Enemies); Q(X_Chars)

    local tool = ch:FindFirstChildOfClass("Tool")
    if #gather == 0 or not tool then return end
    local wt = tool:GetAttribute("WeaponType")
    if wt ~= "Melee" and wt ~= "Sword" then return end

    local seed = 0
    pcall(function() seed = X_Net.seed:InvokeServer() end)
    local R1 = X_Net["RE/RegisterAttack"]
    local R2 = X_Net["RE/RegisterHit"]
    if not R1 or not R2 then return end
    R1:FireServer()

    local head = gather[1][1]:FindFirstChild("Head")
    if not head then return end
    R2:FireServer(head, gather, {})

    if REMOTE_TARGET then
        local code = "RE/RegisterHit"
        local t = math.floor(Workspace:GetServerTimeNow() / 10 % 10) + 1
        local encoded = string.gsub(code, ".", function(s)
            return string.char(bit32.bxor(string.byte(s), t))
        end)
        local finalid = bit32.bxor(REMOTE_ID + 909090, seed * 2)
        pcall(function()
            -- cloneref() duoc type la Instance -> checker bao
            -- "Key 'FireServer' not found in external type 'Instance'".
            -- Cast sang any de tat kiem tra type; runtime van chay binh thuong.
            local re = cloneref(REMOTE_TARGET) :: any
            re:FireServer(encoded, finalid, head, gather)
        end)
    end
end

-- đường thứ 3: CombatUtil + highlight damage
local CUtil = nil
do
    local ok, m = pcall(require, waitChild(X_Modules, "CombatUtil", 6))
    if ok then CUtil = m end
end

function ATK.CombatPass()
    local c = LP.Character
    if not c then return end
    local r = c:FindFirstChild("HumanoidRootPart")
    local t = c:FindFirstChildOfClass("Tool")
    if not (r and t) then return end
    if not X_Net then return end
    local hit = X_Net["RE/RegisterHit"]
    local atk = X_Net["RE/RegisterAttack"]
    if not (hit and atk) then return end

    local id = tostring(LP.UserId):sub(2, 4) .. tostring(coroutine.running()):sub(11, 15)
    local fired = false
    local w = CUtil and CUtil:GetWeaponName(t)
    local folder = X_Enemies
    if not folder then return end
    local r2 = auraR2()
    local rx, ry, rz = r.Position.X, r.Position.Y, r.Position.Z
    for _, m in ipairs(folder:GetChildren()) do
        local h = m:FindFirstChild("HumanoidRootPart")
        local u = m:FindFirstChild("Humanoid")
        if h and u and u.Health > 0 and auraHit(m) then
            local dx = h.Position.X - rx
            local dy = h.Position.Y - ry
            local dz = h.Position.Z - rz
            if (dx * dx + dy * dy + dz * dz) <= r2 then
                if not fired then atk:FireServer(); fired = true end
                hit:FireServer(h, { { m, h } }, nil, nil, id)
                if CUtil and w then
                    pcall(function() CUtil:ApplyDamageHighlight(m, c, w, h) end)
                end
            end
        end
    end
end

-- tắt camera shake nếu có
pcall(function()
    local Util = ReplicatedStorage:FindFirstChild("Util")
    local CS = Util and Util:FindFirstChild("CameraShaker")
    if CS then
        local cam = require(CS)
        if cam and cam.Stop then cam:Stop() end
    end
end)

local function startAttackLoops()
    -- Aura KHONG phu thuoc K.Enabled: bat aura la danh ngay, ke ca khi farm OFF.
    -- Moi duong co cong tac rieng (K.AuraFast / K.AuraHac / K.AuraCombat).
    -- `~= false` => thieu key thi coi nhu BAT (tuong thich ban cu).
    task.spawn(function()
        while ATK.Running do
            if K.AutoAttack and K.AuraFast ~= false then
                pcall(ATK.FastCore)
            end
            task.wait(math.max(K.AuraTick or ATK.Rate, 0.016))
        end
    end)
    bind(RunService.Heartbeat, function()
        if K.AutoAttack and K.AuraHac ~= false then
            pcall(ATK.HacExecute)
        end
    end)
    task.spawn(function()
        while ATK.Running do
            if K.AutoAttack and K.AuraCombat ~= false then
                pcall(ATK.CombatPass)
            end
            task.wait(0.02)
        end
    end)
end



local running = true
ATK.Running = true

-- 1) BOOST FPS.
--
-- BAI HOC DAT NHAT O DAY: "boost FPS" va "chay vong lap lien tuc" la hai viec
-- nguoc nhau. Ban truoc quet map moi 0.5s trong 20 giay dau — 40 lan
-- `Workspace:GetDescendants()` tren map hang tram nghin part, cong them mot luot
-- quet `game` cho am thanh. CPU kin, client khong kip gui input: nguoi dung DUNG
-- IM khong di chuyen duoc, ca map trong nhu dung hinh. Cong cu "tang FPS" ay da
-- tu bop may.
--
-- Nen gio tach han hai loai cong viec (xem `Opt.sweep` / `Opt.settings`):
--
--   * CAU HINH (RE)  — vai phep gan thuoc tinh toan cuc, KHONG duyet cay.
--     Lap lai duoc thoai mai. Day la toan bo noi dung cua RAMP (K.BoostRamp giay
--     dau, moi 0.5s) va cua nhip dinh ky (K.OptimizeInterval).
--     Phai lap lai vi game tu ghi de Lighting / chat luong render moi khi
--     respawn hoac doi khu.
--
--   * QUET MAP (DAT) — mot lan `Workspace:GetDescendants()` + mot luot quet
--     Sound. Chi chay: (a) mot lan luc load, (b) khi Workspace co con moi
--     (`Opt.dirty` tu ChildAdded), VA (c) da qua gian cach toi thieu
--     (K.SweepRampGap luc ramp, K.SweepMinGap sau do). Quai spawn lien tuc se
--     bat co lien tuc, nen (c) moi la thu chan no thanh vong lap vo han.
--
-- Chay DOC LAP voi K.Enabled: tat farm van boost.
setStatus({ "Dang toi uu map..." })
pcall(function()
    Workspace.ChildAdded:Connect(function() Opt.dirty = true end)
end)
task.spawn(function()
    local rampUntil = tick() + (K.BoostRamp or 20)
    local force = K.BoostForce or 0
    -- Luot dau: QUET MAP + cau hinh. Day la phan nang nhat, chi chay mot lan.
    Opt.boost(true)
    local nextSweep = tick() + (K.SweepRampGap or 8)
    Opt.print()
    while running do
        -- Nut "Boost ngay" o GUI chi tang K.BoostForce; thay so doi la chay luon.
        local asked = (K.BoostForce or 0) ~= force
        if asked then force = K.BoostForce end

        -- (1) CAU HINH toan cuc — RE, khong duyet cay. Day la toan bo noi dung
        --     cua "ramp": game tu ghi de Lighting / chat luong render moi khi
        --     respawn hoac doi khu, nen lap lai thuong xuyen moi giu duoc.
        if asked or tick() < rampUntil then
            task.wait(0.5)
        else
            task.wait(K.OptimizeInterval or 6)
        end
        Opt.settings()
        Opt.publish()

        -- (2) QUET MAP — DAT. Chi khi co thu moi stream ve VA da qua gian cach
        --     toi thieu. Xem K.SweepRampGap / K.SweepMinGap.
        --
        --     BAN TRUOC cho nay goi Opt.boost(deep) thang trong nhanh ramp, tuc
        --     quet map moi 0.5s trong 20 giay dau = ~40 lan GetDescendants()
        --     tren map hang tram nghin part. CPU kin -> client khong kip gui
        --     input -> NGUOI DUNG DUNG IM, ca map trong nhu dung hinh.
        local now = tick()
        if asked or (Opt.dirty and now >= nextSweep) then
            Opt.boost(false)         -- quet map (khong lap lai phan cau hinh)
            local gap = (now < rampUntil) and (K.SweepRampGap or 8)
                or (K.SweepMinGap or 30)
            nextSweep = tick() + gap
        end
    end
end)

-- 2) auto attack
startAttackLoops()

-- 3) farm loop
task.spawn(function()
    lastKillAt = tick()
    while running do
        local ok, err = pcall(function()
            if K.Enabled then
                farmOnce()
            else
                setPhase("idle")
                releaseHold()
                setNoclip(false)
                setStatus({ "Tam dung.", "Bat lai bang nut ON." })
                task.wait(0.3)
            end
        end)
        if not ok then
            setStatus({ "Loi: " .. tostring(err) })
            task.wait(0.8)
        else
            RunService.Heartbeat:Wait()
        end
    end
end)

-- 4) auto haki + auto equip (vong lap rieng, nhip cham -> khong spam remote)
-- Auto Haki KHONG phu thuoc K.Enabled: bat haki la co hieu luc ca khi farm OFF
-- (giong aura). Moi ham tu kiem tra cong tac rieng cua no.
task.spawn(function()
    while running do
        pcall(AH.autoHaki)
        pcall(AH.autoEquip)
        task.wait(0.2)
    end
end)

-- Nhan vat moi = mang song moi: haki trong Blox Fruits TAT san khi hoi sinh, nen
-- cap lai luot thu nhanh. (Vong lap autoHaki tu no cung bat lai duoc, nhung cap
-- lai o day giup haki bat som thay vi phai cho het nhip lui 5 giay.)
task.spawn(function()
    while running do
        pcall(function()
            LP.CharacterAdded:Wait()
        end)
        AH.fastTries = 0
        AH.lastToggleAt = 0
        AH.sawOn = false
    end
end)

getgenv().KeelUnhook = function()
    running = false
    K.Enabled = false
    tweenToken += 1
    if ATK then ATK.Running = false end
    running = false
    setPhase("idle")
    releaseHold()
    releasePins()
    setNoclip(false)
    clearMarks()
    for _, c in ipairs(conns) do
        pcall(function()
            c:Disconnect()
        end)
    end
    table.clear(conns)
    table.clear(tagged)
    table.clear(spawnBook)
    table.clear(knownMobs)
    table.clear(healthWatch)
    if gui then
        gui:Destroy()
    end
    getgenv().KeelUnhook = nil
end

print("[Keel] loaded  tween=" .. K.TweenSpeed .. "  bring=" .. K.BringDistance .. "  spawnR=" .. K.SpawnBringRadius .. "  stall=" .. K.StallSeconds .. "s  Y+" .. K.FarmYOffset)
