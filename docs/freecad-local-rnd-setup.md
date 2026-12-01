# Hermes Local 設定 FreeCAD 26.3 RC3

目標只有一條：**Hermes Desktop Local → FreeCAD MCP → FreeCAD 26.3 RC3 → 合成 CAD／STEP 測試**。

本文件是本機執行手冊。下載檔與程式介面已核對；Mac 上的安裝、連線與幾何結果仍需實際執行，初始狀態為 **NOT_RUN**。沿用已有安裝中符合下列要求的元件，保留其他 app、設定與服務。

## 1. 必要元件

| 元件 | 本輪用途 |
| --- | --- |
| Hermes Desktop Local | 唯一的本機執行者；使用同一 Local device/profile |
| Terminal & Processes、File Operations | 讀文件、下載、建立專用環境與檔案 |
| FreeCAD 26.3 RC3 ARM64 | 唯一的 CAD 與 RPC 執行版本 |
| 此 fork 的 server 與 addon | 同一 checkout，避免 protocol 不符 |
| uv ＋專用 Python 3.12 環境 | 執行外部 MCP server，與 FreeCAD bundled Python 分開 |
| ~/work/freecad-rd | 本輪 app、profile、checkout 與合成輸出 |

FreeCAD 固定 release：[26.3rc3](https://github.com/FreeCAD/FreeCAD/releases/tag/26.3rc3)。對應 source commit 為 77cb1408b6e8c9f6a10641188d9955503b342177，內部版本為 26.3.0 RC3。它是 Release Candidate；本輪只使用合成檔案與副本。

## 2. 先讓 Hermes 取得本機工具

在 Hermes Desktop 的 **Capabilities → Tools**：

1. 若有 Configuring selector，選目前 Local device/profile。
2. 開啟 **Terminal & Processes**、**File Operations**。
3. Terminal & Processes 的 **Execution backend** 選 **Local**，確認 Ready／In use。
4. 保留現有 Approval mode，另開同 profile 的新對話。

讓 Hermes 實際呼叫 terminal 與 read_file，成功後才開始設定。右側供人使用的 Terminal pane 不代表 agent 已有 terminal tool。缺少工具時，只回報需要開啟的 capability；不要用 browser 內的 subprocess 繞過限制。

可直接貼給 Hermes：

> 由你這個 Hermes Desktop Local agent 完成本文件。先實際驗證 terminal 與 read_file，再用 Git／curl 讀取全文與 repo 的 AGENTS.md。使用 ~/work/freecad-rd；只設定 FreeCAD 26.3 RC3、此 fork 的 MCP 與合成測試。保留其他 app、設定與服務。不做全機軟體或資料盤點。遇到確定性錯誤不要重播；指出障礙、換合理路徑，或回報缺少的能力。完成後交付真實版本、檔案位置、工具呼叫與測試結果。

## 3. 取得文件與 MCP checkout

公開 Markdown 可由 Hermes 的 terminal 直接讀取，不需 web_extract 或真實瀏覽器 profile：

```bash
curl --fail --location --max-time 30 \
  https://raw.githubusercontent.com/metaverse-digital-creative/freecad-mcp/docs/freecad-local-rnd-setup/docs/freecad-local-rnd-setup.md
```

只讀此任務必要的環境資訊：Mac 系統／架構、工作目錄空間、Git／uv 是否可用，以及目前 Local/profile 的工具狀態。

```bash
export FREECAD_RND_ROOT="$HOME/work/freecad-rd"
mkdir -p "$FREECAD_RND_ROOT/apps" "$FREECAD_RND_ROOT/downloads" "$FREECAD_RND_ROOT/runs"
sw_vers
uname -m
df -h "$FREECAD_RND_ROOT"
command -v git
command -v uv
```

若 uv 確認不存在，使用既有 Homebrew 安裝 uv；已有就沿用。uv 會為專案選用 Python 3.12，不變更系統預設 Python。FreeCAD app 內附的 Python 留給 addon 使用，不往 bundle 安裝 MCP 套件。

首次 clone：

```bash
git clone --single-branch --branch docs/freecad-local-rnd-setup \
  https://github.com/metaverse-digital-creative/freecad-mcp.git \
  "$FREECAD_RND_ROOT/mcp"
```

若 mcp 目錄已存在，先核對 remote、HEAD 與 worktree，沿用正確 checkout；不覆蓋既有修改。由此 repo 根目錄執行：

```bash
git status --short --branch
git rev-parse HEAD
uv sync --locked --python 3.12 --no-dev
.venv/bin/python --version
.venv/bin/freecad-mcp --help
```

記錄實際 Python、server/addon 版本與命令結果。CLI 可啟動不等於 Mac GUI／MCP 已連線；完成條件是後面的真實 MCP／CAD 往返。

## 4. 安裝唯一的 CAD 版本

官方檔案：[FreeCAD_26.3rc3-macOS15-arm64.dmg](https://github.com/FreeCAD/FreeCAD/releases/download/26.3rc3/FreeCAD_26.3rc3-macOS15-arm64.dmg)。先確認本機適合這個 ARM64／macOS asset，實際相容性由後面的啟動測試驗證。

```bash
rc_dmg="$FREECAD_RND_ROOT/downloads/FreeCAD_26.3rc3-macOS15-arm64.dmg"
if [ -e "$rc_dmg" ]; then
  printf '%s\n' '保留既有下載，先檢查 checksum。'
else
  curl --fail --location --output "$rc_dmg" \
    https://github.com/FreeCAD/FreeCAD/releases/download/26.3rc3/FreeCAD_26.3rc3-macOS15-arm64.dmg
fi
printf '%s  %s\n' \
  763fde63828840d2a75dea99abdee1d8f487cbf152f335c34a54b15981940af3 \
  "$rc_dmg" | shasum -a 256 -c -
```

checksum 不符就停止。確認 DMG 內的實際 app，再複製成：

```text
~/work/freecad-rd/apps/FreeCAD-26.3-RC3.app
```

若該位置已有 app，先核對版本與來源；不覆寫不明安裝。遵循 macOS 正常來源／權限檢查，若有必要批准，回報具體系統提示。

## 5. 專用 profile 與 addon

先建立目錄；FreeCAD 在目錄不存在時可能忽略指定路徑：

```bash
mkdir -p "$FREECAD_RND_ROOT/profiles/26.3rc3/config"
mkdir -p "$FREECAD_RND_ROOT/profiles/26.3rc3/data/Mod"
mkdir -p "$FREECAD_RND_ROOT/profiles/26.3rc3/tmp"
```

從 MCP checkout 複製同版 addon，目標必須直接包含 FreeCADMCP/InitGui.py：

```bash
cp -R "$FREECAD_RND_ROOT/mcp/addon/FreeCADMCP" \
  "$FREECAD_RND_ROOT/profiles/26.3rc3/data/Mod/"
test -f "$FREECAD_RND_ROOT/profiles/26.3rc3/data/Mod/FreeCADMCP/InitGui.py"
```

若目標 addon 已存在，先比對版本並保留備份，不形成重複巢狀目錄。

為讓 Hermes 以本機檔案工具完成啟動，在這個新建專用 profile 的 data/freecad_mcp_settings.json 寫入以下 JSON；若已有設定檔，先讀取並精確合併這三個欄位，保留其餘值：

```json
{
  "auto_start_rpc": true,
  "remote_enabled": false,
  "allowed_ips": "127.0.0.1"
}
```

這只讓此 R&D profile 在 app 開啟時啟動 addon RPC；不變更其他 profile。此行為已在固定 addon 的 [InitGui.py](https://github.com/neka-nat/freecad-mcp/blob/72ec8af8c2dd44455532c2aed643e93ff9cb7512/addon/FreeCADMCP/InitGui.py) 與 [settings.py](https://github.com/neka-nat/freecad-mcp/blob/72ec8af8c2dd44455532c2aed643e93ff9cb7512/addon/FreeCADMCP/rpc_server/settings.py) 核對，Mac 實際自動啟動仍須測試。

由 Hermes 的 terminal/background process 能力啟動下列 GUI，記錄 PID 與輸出；不要因 GUI 長駐而反覆啟動新 instance：

```bash
env \
  FREECAD_USER_HOME="$FREECAD_RND_ROOT/profiles/26.3rc3/config" \
  FREECAD_USER_DATA="$FREECAD_RND_ROOT/profiles/26.3rc3/data" \
  FREECAD_USER_TEMP="$FREECAD_RND_ROOT/profiles/26.3rc3/tmp" \
  "$FREECAD_RND_ROOT/apps/FreeCAD-26.3-RC3.app/Contents/MacOS/FreeCAD" \
  --user-cfg "$FREECAD_RND_ROOT/profiles/26.3rc3/config/user.cfg" \
  --system-cfg "$FREECAD_RND_ROOT/profiles/26.3rc3/config/system.cfg"
```

RPC 預期是 127.0.0.1:9875。先識別既有 listener，不終止其他程序來搶埠。只有這個 26.3 RC3 app 啟動本輪 RPC。

```bash
lsof -nP -iTCP:9875 -sTCP:LISTEN
```

profile 路徑支援已核對 [RC3 source](https://github.com/FreeCAD/FreeCAD/blob/77cb1408b6e8c9f6a10641188d9955503b342177/src/App/ApplicationDirectories.cpp)。這是設定目錄隔離，不是 OS sandbox。

## 6. 由 Hermes Local 連接 MCP

在相同 Local device/profile 的 **Capabilities → Connectors → Add server**，使用 STDIO，名稱 byte-freecad-rnd。Hermes 可透過已核實的同 profile 設定介面完成配置；若必須使用 Desktop 表單，先由 Hermes 產生實際絕對路徑與精確欄位值。

同 profile 的設定內容如下。僅合併此 server，不覆蓋其他設定；/ABSOLUTE/PATH 必須換成實際 Mac 路徑：

```yaml
mcp_servers:
  byte-freecad-rnd:
    command: /ABSOLUTE/PATH/TO/freecad-rd/mcp/.venv/bin/freecad-mcp
    args:
      - --host
      - localhost
      - --only-text-feedback
```

另開同一 Local/profile 的新 chat，確認工具真的被發現。9875 是 addon 的 XML-RPC，不是要貼給 MCP client 的 HTTP/SSE URL。GUI 版本取決於 listener 所屬 app；不能靠 headless binary 的設定推定 GUI 版本。

由 Hermes 實際呼叫 get_rpc_status、list_documents，再用 execute_code 讀取：

```python
import FreeCAD as App
print("VERSION", App.Version())
print("APP_HOME", App.getHomePath())
print("DATA", App.getUserAppDataDir())
```

必須確認為 **26.3 RC3**、正確 app，以及 profiles/26.3rc3/data。版本或路徑不符就停止幾何操作，先修正 routing。本輪只用 GUI RPC 的 execute_code，不呼叫 execute_code_headless，也不透過 PATH 搜尋其他 FreeCAD 程式啟動工作。可選 screenshots 被 --only-text-feedback 抑制；它不是唯讀權限，需要畫面時使用 get_view。

## 7. 單一合成 CAD／STEP 測試

讓 Hermes 透過已連線的 MCP 執行下列合成案例。每次建立新的文件與 run 目錄，只關閉自己建立的測試文件。

```python
import datetime
import hashlib
import json
import math
from pathlib import Path
import uuid
import FreeCAD as App
import Part

run_id = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%dT%H%M%SZ") + "-" + uuid.uuid4().hex[:8]
run_dir = Path.home() / "work" / "freecad-rd" / "runs" / run_id
run_dir.mkdir(parents=True, exist_ok=False)
doc = App.newDocument("RC3_Synthetic_" + uuid.uuid4().hex[:8])
obj = doc.addObject("Part::Feature", "Plate")
obj.Shape = Part.makeBox(40, 30, 10).cut(Part.makeCylinder(3, 10, App.Vector(20, 15, 0)))
doc.recompute()
expected_volume = 12000 - 90 * math.pi

def check_shape(shape, tolerance):
    assert shape.isValid(), "invalid shape"
    assert len(shape.Solids) == 1, "expected one solid"
    assert abs(shape.Volume - expected_volume) < tolerance, "volume mismatch"
    box = shape.BoundBox
    assert all(abs(a - b) < tolerance for a, b in zip((box.XLength, box.YLength, box.ZLength), (40, 30, 10))), "bbox mismatch"

check_shape(obj.Shape, 1e-6)
fcstd_path = run_dir / "plate.FCStd"
step_path = run_dir / "plate.step"
doc.saveAs(str(fcstd_path))
Part.export([obj], str(step_path))
step_shape = Part.read(str(step_path))
check_shape(step_shape, 1e-4)
App.closeDocument(doc.Name)
readback = App.openDocument(str(fcstd_path))
native_shape = readback.getObject("Plate").Shape
check_shape(native_shape, 1e-6)
report = {"case": "rc3-plate-v1", "at_utc": run_id, "freecad_version": App.Version(), "expected_volume_mm3": expected_volume, "native_volume_mm3": native_shape.Volume, "step_volume_mm3": step_shape.Volume, "sha256": {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in (fcstd_path, step_path)}, "result": "PASS"}
(run_dir / "result.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
print("RC3_CAD_STEP_PASS", str(run_dir))
```

PASS 報告只在所有 assertions 成功後產生。另以 get_view 或 GUI 檢查孔的位置與形狀。這驗證固定幾何、保存重開及 STEP 往返，不等於加工放行。原始錯誤、時間與檔案 hash 留在本機 run 目錄。

## 8. 完成條件與失敗處理

| 驗收 | 初始狀態 |
| --- | --- |
| Hermes Local 的 terminal／read_file 真實成功 | NOT_RUN |
| RC3 DMG checksum、app、實際版本與 profile 正確 | NOT_RUN |
| 同版 addon/server、loopback RPC、Hermes tools discovery | NOT_RUN |
| 固定合成幾何、FCStd 重開、STEP 讀回與畫面檢查 | NOT_RUN |

同一個確定性錯誤在前提未變時不重試。讀文件改用 Git／curl；工具沒啟用就回報所需的 Desktop capability；timeout 先查工作狀態，不盲目重送變更。若停止 RPC／退出本輪 app，僅處理已識別的 RC3 R&D 程序與該 connector。

Hermes 結束時只回報：實際完成步驟、App／MCP／Python 版本、指定 profile／路徑、工具結果、合成產物與未通過項目。未執行或被跳過的項目不能寫 PASS。不要操作真實工廠檔案、傳送 NC 或控制機台。

必要參考：[MCP 安裝與 Python 分工](https://github.com/neka-nat/freecad-mcp/blob/72ec8af8c2dd44455532c2aed643e93ff9cb7512/docs/installation.md)、[Hermes MCP](https://hermes-agent.nousresearch.com/docs/user-guide/features/mcp)、[Hermes Desktop Local／Capabilities](https://hermes-agent.nousresearch.com/docs/user-guide/multi-connection-desktop)。
