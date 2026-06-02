import owlkettle
import owlkettle/adw
import std/[strutils, times, os, math]
import std/[json, jsonutils]

# Native GTK bindings needed to inject the custom stylesheet
import owlkettle/bindings/gtk

type
  ViewMode = enum
    ModeDashboard, ModeMonthDetail

  EntryRecord = object
    amount: float
    dateStr: string

  MonthRecord = object
    incomeEntries: seq[EntryRecord]
    amountPaid: string
    lastPaidDate: string

  SaveData = object
    records: array[12, MonthRecord]
    runningTotal: float

# 1. THE DATA MODEL
viewable App:
  viewMode: ViewMode = ModeDashboard
  selectedMonthIdx: int = 0
  initialized: bool = false
  
  records: array[12, MonthRecord]
  income: string = "0"
  runningTotal: float = 0.0
  months: seq[string] = @[
    "January", "February", "March", "April", "May", "June", 
    "July", "August", "September", "October", "November", "December"
  ]

# 2. CALCULATION & UTILITY LOGIC
const DataFile = "tithing_data.json"

proc getTotalIncome(app: AppState, idx: int): float =
  for entry in app.records[idx].incomeEntries:
    result += entry.amount

proc getTitheGoal(app: AppState, idx: int): float =
  result = app.getTotalIncome(idx) * 0.1

proc getTitheGoalRounded(app: AppState, idx: int): int =
  result = app.getTitheGoal(idx).ceil().toInt()

proc recalculateTotal(app: AppState) =
  app.runningTotal = 0.0
  for i in 0..11:
    let exactTithe = app.getTitheGoal(i)
    if exactTithe > 0:
      app.runningTotal += exactTithe.ceil()

proc save(app: AppState) =
  let data = SaveData(
    records: app.records,
    runningTotal: app.runningTotal
  )
  writeFile(DataFile, data.toJson().pretty())

proc load(app: AppState) =
  app.runningTotal = 0.0
  for i in 0..11:
    app.records[i] = MonthRecord(incomeEntries: @[], amountPaid: "0", lastPaidDate: "")
    
  if fileExists(DataFile):
    try:
      let data = readFile(DataFile).parseJson().jsonTo(SaveData)
      for i in 0..11:
        app.records[i] = data.records[i]
      app.recalculateTotal()
    except:
      echo "Failed to load save file, starting with defaults."
  else:
    echo "No save file found."

proc isNumeric(s: string): bool =
  if s == "": return true
  for c in s:
    if c notin {'0'..'9', '.'}: return false
  return true

# --- 3. THE UI CYBERPUNK DARK THEME ---
const CustomTheme = """
  /* Deep obsidian backdrop override */
  .tithing-dashboard {
    background-color: #0d0e12;
  }
  
  /* Bright white/silver main labels for clear contrast */
  .main-title {
    color: #f0f2f5;
    font-size: 24px;
    padding-bottom: 4px;
    text-shadow: 0 0 10px rgba(240, 242, 245, 0.2);
  }
  .detail-title {
    color: #f0f2f5;
    font-size: 26px;
    padding-bottom: 8px;
    font-weight: bold;
    text-shadow: 0 0 12px rgba(0, 242, 254, 0.3);
  }
  
  /* Cyberpunk Dark Maroon / Crimson Accents */
  .accent-maroon {
    color: #ff2e54;
    font-size: 18px;
    font-weight: bold;
    text-shadow: 0 0 8px rgba(255, 46, 84, 0.4);
  }
  .accent-maroon-sm {
    color: #ff3366;
    font-weight: bold;
  }
  
  /* Dark grey containers with subtle neon blue borders */
  .month-card {
    background-color: #161920;
    border: 1px solid #2a2f3d;
    border-radius: 8px;
    padding: 16px;
  }
  .month-card:hover {
    border-color: #00f2fe;
    background-color: #1c212b;
    box-shadow: 0 0 10px rgba(0, 242, 254, 0.2);
  }
  .detail-pane {
    background-color: #161920;
    border: 1px solid #2a2f3d;
    border-radius: 8px;
    padding: 24px;
    box-shadow: 0 0 15px rgba(0, 0, 0, 0.5);
  }
  
  /* Form components override */
  entry {
    background-color: #0d0e12;
    color: #ffffff;
    border: 1px solid #2a2f3d;
    border-radius: 6px;
  }
  entry:focus {
    border-color: #00f2fe;
    box-shadow: 0 0 5px rgba(0, 242, 254, 0.3);
  }
  
  /* Standard Labels inside dark views */
  label {
    color: #c9d1d9;
  }
  .bold {
    font-weight: bold;
    color: #ffffff;
  }
  .dim-label {
    color: #8b949e;
  }
  
  /* Neon Blue / Cyan Interactive Elements */
  button.suggested-action {
    background-color: #005f73;
    color: #00f2fe;
    border: 1px solid #00f2fe;
    font-weight: bold;
    box-shadow: 0 0 8px rgba(0, 242, 254, 0.2);
  }
  button.suggested-action:hover {
    background-color: #00f2fe;
    color: #0d0e12;
    box-shadow: 0 0 12px rgba(0, 242, 254, 0.5);
  }
  
  button.flat {
    color: #00f2fe;
  }
  button.flat:hover {
    background-color: rgba(0, 242, 254, 0.1);
  }
  
  button.linked {
    color: #8b949e;
    border: 1px solid #2a2f3d;
    background-color: #0d0e12;
  }
  button.linked:hover {
    color: #ffffff;
    border-color: #8b949e;
  }
  
  /* Stark Red / Neon Pink Destructive Actions */
  .delete-btn {
    margin-left: auto;
    color: #ff5555;
    font-weight: bold;
    padding: 6px 12px;
    border-radius: 6px;
    background-color: #2c161a;
    border: 1px solid #ff5555;
    box-shadow: 0 0 6px rgba(255, 85, 85, 0.1);
  }
  .delete-btn:hover {
    background-color: #ff5555;
    color: #0d0e12;
    box-shadow: 0 0 10px rgba(255, 85, 85, 0.4);
  }
  
  .back-btn-container {
    margin-right: auto;
    padding-top: 10px;
  }
  
  separator {
    background-color: #2a2f3d;
  }
"""

proc applyCustomStyles() =
  let provider = gtk_css_provider_new()
  gtk_css_provider_load_from_data(provider, CustomTheme, CustomTheme.len)
  
  gtk_style_context_add_provider_for_display(
    gdk_display_get_default(),
    provider,
    1000
  )

# 4. THE VIEW
method view(app: AppState): Widget =
  if not app.initialized:
    app.load()
    applyCustomStyles() 
    app.initialized = true

  result = gui:
    Window:
      title = "Tithing Dashboard 2026 [CYBER-LINK v1.0]"
      defaultSize = (780, 850)
      style = [StyleClass("tithing-dashboard")]

      Box(orient = OrientY, spacing = 20, margin = 25):
        if app.viewMode == ModeDashboard:
          # --- DASHBOARD VIEW ---
          Box(orient = OrientY, spacing = 6):
            Label(text = "SYSTEM OVERVIEW // CORE LEDGER"):
              style = [StyleClass("main-title"), StyleClass("bold")]
            Label(text = "Total Contributions (Rounded): $" & app.runningTotal.formatFloat(ffDecimal, 0)):
              style = [StyleClass("accent-maroon")]
          
          Separator()

          Box(orient = OrientY, spacing = 12):
            for i in countup(0, 11, 3):
              Box(orient = OrientX, spacing = 12):
                for j in 0..2:
                  let targetIdx = i + j
                  if targetIdx < 12:
                    Box(orient = OrientY, spacing = 8):
                      style = [StyleClass("month-card")]
                      
                      Label(text = app.months[targetIdx], xAlign = 0):
                        style = [StyleClass("bold"), LabelTitle4]
                      
                      Label(text = "Target: $" & $app.getTitheGoalRounded(targetIdx), xAlign = 0):
                        style = [StyleClass("accent-maroon-sm")]
                      
                      Button(text = "Access Segment"):
                        style = [StyleClass("flat")]
                        proc clicked() =
                          app.selectedMonthIdx = targetIdx
                          app.viewMode = ModeMonthDetail
                          discard app.redraw()

        else:
          # --- MONTH DETAIL VIEW ---
          Label(text = app.months[app.selectedMonthIdx] & " Data Stream", xAlign = 0.5):
            style = [StyleClass("detail-title")]

          Box(orient = OrientY, spacing = 16):
            style = [StyleClass("detail-pane")]

            # Income Entry Form
            Box(orient = OrientY, spacing = 6):
              Label(text = "Input Inbound Transaction Value ($):", xAlign = 0)
              Box(orient = OrientX, spacing = 10):
                Entry(text = app.income):
                  proc changed(text: string) =
                    if isNumeric(text): app.income = text
                Button(text = "Inject Entry"):
                  style = [StyleClass("suggested-action")]
                  proc clicked() =
                    try:
                      let val = app.income.parseFloat()
                      if val > 0:
                        let currentTimestamp = now().format("M/d")
                        let newEntry = EntryRecord(amount: val, dateStr: currentTimestamp)
                        app.records[app.selectedMonthIdx].incomeEntries.add(newEntry)
                        app.income = ""
                        app.records[app.selectedMonthIdx].amountPaid = $app.getTitheGoalRounded(app.selectedMonthIdx)
                        app.recalculateTotal()
                        app.save()
                        discard app.redraw()
                    except ValueError: discard

            Separator()

            # Income History List
            Label(text = "Transaction History Log", xAlign = 0):
              style = [StyleClass("bold")]
            
            Box(orient = OrientY, spacing = 4):
              for entryIdx, entry in app.records[app.selectedMonthIdx].incomeEntries:
                let deleteIdx = entryIdx
                
                Box(orient = OrientX, spacing = 12):
                  Label(text = "• [" & entry.dateStr & "]  $" & entry.amount.formatFloat(ffDecimal, 2), xAlign = 0)
                  
                  Button(text = "Purge"):
                    style = [StyleClass("delete-btn")]
                    proc clicked() =
                      app.records[app.selectedMonthIdx].incomeEntries.delete(deleteIdx)
                      app.records[app.selectedMonthIdx].amountPaid = $app.getTitheGoalRounded(app.selectedMonthIdx)
                      app.recalculateTotal()
                      app.save()
                      discard app.redraw()

            Separator()

            # Bottom Metrics Display
            Box(orient = OrientY, spacing = 10):
              Label(text = "Gross Stream Volume: $" & app.getTotalIncome(app.selectedMonthIdx).formatFloat(ffDecimal, 2), xAlign = 0):
                style = [StyleClass("bold")]
              
              Label(text = "Calculated Rate (10%): $" & app.getTitheGoal(app.selectedMonthIdx).formatFloat(ffDecimal, 2), xAlign = 0):
                style = [StyleClass("dim-label"), StyleClass("italic")]
              
              Label(text = "Target Allocation: $" & $app.getTitheGoalRounded(app.selectedMonthIdx), xAlign = 0):
                style = [StyleClass("accent-maroon")]
              
              if app.records[app.selectedMonthIdx].lastPaidDate != "":
                Label(text = "Committed to Net: " & app.records[app.selectedMonthIdx].lastPaidDate, xAlign = 0):
                  style = [StyleClass("dim-label"), StyleClass("italic")]

              Button(text = "Commit Metrics & Encrypt"):
                style = [StyleClass("suggested-action")]
                proc clicked() =
                  app.records[app.selectedMonthIdx].amountPaid = $app.getTitheGoalRounded(app.selectedMonthIdx)
                  app.recalculateTotal()
                  app.records[app.selectedMonthIdx].lastPaidDate = now().format("yyyy-MM-dd")
                  app.viewMode = ModeDashboard
                  app.save()
                  discard app.redraw()

              # Bottom-left isolated container for back navigation
              Box(orient = OrientX):
                style = [StyleClass("back-btn-container")]
                Button(text = "← Main Term"):
                  style = [StyleClass("linked")]
                  proc clicked() = 
                    app.viewMode = ModeDashboard
                    discard app.redraw()

# 5. START APP
adw.brew(gui(App()))