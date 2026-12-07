B4J=true
Group=Classes
ModulesStructureVersion=1
Type=Class
Version=10.7
@EndOfDesignText@
' Cross-platform preferences dialog. Values are read into controller draft state
' before commit. Presentation and controls are platform specific:
'   B4J  - a JavaFX modal window (ShowAndWait) with JavaFX controls.
'   B4A  - a full-screen overlay built on top of the owner Activity with native
'          Android controls.
'   B4i  - not implemented yet (returns False); the shared call sites still compile.
' Custom preferences go through renderers registered with RegisterCustomRenderer,
' following the same create/read/validate/refresh/dispose lifecycle everywhere.
Sub Class_Globals
	Private Showing As Boolean
	Private xui As XUI
	#If B4J
	Private fx As JFX
	Private OwnerForm As Form
	Private DialogForm As Form
	Private DialogScroll As ScrollPane
	Private HeaderPanel As B4XView
	Private HeaderTitle As Label
	Private HeaderClose As Button
	Private DragStartX, DragStartY, DragLeft, DragTop As Double
	Private HeaderHeight As Int = 44
	Private Dragging As Boolean
	Private DialogHeight As Int
	#Else If B4A
	Private OwnerForm As Activity
	Private OverlayPanel As Panel
	Private Card As Panel
	Private Form As ScrollView
	Private TitleLabel As Label
	Private FilePicker As ContentChooser
	Private OverlayHost As B4XView
	Private CardWidth As Int
	Private CardHeight As Int
	Private PendingFileId As String
	Private PendingCopy As Boolean
	Private PendingDirId As String
	#Else
	Private OwnerForm As Page
	#End If
	#If B4J
	Private ContentPane As B4XView
	#End If
	Private Controller As PrefsController
	Private Model As PrefsModel
	Private Localization As PrefsLocalization
	Private Theme As PrefsTheme
	Private UpdatingChoice As Boolean
	Private ChoiceSearch As Map
	Private ChoiceLastFilter As Map
	Private SwitchStates As Map
	Private SwitchTracks As Map
	Private SwitchKnobs As Map
	Private SwitchHosts As Map
	#If B4J
	Private FileProvider As PrefsFileProvider
	#End If
	Private CustomRenderers As Map
	Private CustomHandles As Map
	Private BuildError As String
	Private Callback As Object
	Private EventPrefix As String
	Private Controls As Map
	Private ControlTypes As Map
	Private TitleLabels As Map
	Private SectionLabels As Map
	Private SliderLabels As Map
	Private SliderMin As Map
	Private SliderMax As Map
	Private MultiValues As Map
	Private ActionButtons As Map
	Private BrowseButtons As Map
	Private ClearButtons As Map
	Private RevealIcons As Map
	Private RevealedFields As Map
	Private PasswordRevealed As Map
	Private StatusLabel As Label
	Private SaveButton As Button
	Private CancelButton As Button
	Private ResetButton As Button
	Private LanguageButton As Button
	Private ThemeButton As Button
	Private Saved As Boolean
	Private RowTop As Int
	#If B4J
	Private ContentWidth As Int
	Private InputLeft As Int
	#End If
End Sub

Public Sub Initialize (Owner As Object, ValueController As PrefsController, Definition As PrefsModel, L10n As PrefsLocalization, UiTheme As PrefsTheme, Provider As PrefsFileProvider, Renderers As Map, Target As Object, TargetEvent As String)
	OwnerForm = Owner
	Controller = ValueController
	Model = Definition
	Localization = L10n
	Theme = UiTheme
	#If B4J
	FileProvider = Provider
	#End If
	CustomRenderers = Renderers
	Callback = Target
	EventPrefix = TargetEvent
	ChoiceLastFilter.Initialize
	SwitchStates.Initialize
	SwitchTracks.Initialize
	SwitchKnobs.Initialize
	SwitchHosts.Initialize
End Sub

' B4A only: hosts the overlay in a caller-owned view (for example a B4XPages
' page root) instead of the raw Activity. This is required when the platform
' title bar is drawn as an overlay on top of the Activity, otherwise the top of
' the dialog is hidden behind it. Ignored on B4J and B4i.
Public Sub SetOverlayHost (Host As B4XView)
	#If B4A
	OverlayHost = Host
	#End If
End Sub

' Shows the dialog. On B4J this blocks until the window closes and returns whether
' the draft was committed. On B4A it builds an overlay and returns immediately;
' the Saved result is delivered through the _DialogClosed event instead.
Public Sub Show As Boolean
	Controller.BeginDraft
	Controls.Initialize
	ControlTypes.Initialize
	TitleLabels.Initialize
	SectionLabels.Initialize
	SliderLabels.Initialize
	SliderMin.Initialize
	SliderMax.Initialize
	MultiValues.Initialize
	ActionButtons.Initialize
	BrowseButtons.Initialize
	ClearButtons.Initialize
	RevealIcons.Initialize
	RevealedFields.Initialize
	PasswordRevealed.Initialize
	CustomHandles.Initialize
	BuildError = ""
	Saved = False
	RowTop = 18
	#If B4J
	ContentWidth = 760
	InputLeft = 240
	#End If
	#If B4J
	Return ShowB4J
	#Else If B4A
	Return ShowB4A
	#Else
	Log("PrefsDialog is not implemented on this platform.")
	Controller.CancelDraft
	Return False
	#End If
End Sub

' True while the dialog is visible. The facade uses this before forwarding a
' live theme change, so a closed or not-yet-shown instance is never touched.
Public Sub IsOpen As Boolean
	Return Showing
End Sub

' Returns the primary view for a preference id, or Null when the id is unknown.
' Switches return the host panel so the track, knob and hit area move together.
Public Sub GetItem (Id As String) As Object
	If SwitchHosts.IsInitialized And SwitchHosts.ContainsKey(Id) Then Return SwitchHosts.Get(Id)
	If Controls.IsInitialized And Controls.ContainsKey(Id) Then Return Controls.Get(Id)
	If ActionButtons.IsInitialized And ActionButtons.ContainsKey(Id) Then Return ActionButtons.Get(Id)
	Return Null
End Sub

' Returns the title view for a preference id, or Null when the id is unknown.
Public Sub GetTitle (Id As String) As Object
	If TitleLabels.IsInitialized And TitleLabels.ContainsKey(Id) Then Return TitleLabels.Get(Id)
	Return Null
End Sub

' Optional host hook: raised after the dialog is built and just before it is shown.
' The host can call GetItem/GetTitle from <prefix>_DialogReady to customize rows.
Private Sub RaiseDialogReady
	If SubExists(Callback, EventPrefix & "_DialogReady") Then
		CallSub(Callback, EventPrefix & "_DialogReady")
	End If
End Sub

' Applies Theme.UiFont / Theme.ButtonBold to the built dialog controls.
Private Sub ApplyUiFonts
	If Theme = Null Then Return
	If Theme.UiFont = Null And Theme.ButtonBold = False Then Return
	#If B4J
	ApplyLabelFont(HeaderTitle, True)
	ApplyLabelFont(StatusLabel, False)
	For Each V As Object In SectionLabels.Values
		ApplyLabelFont(V, False)
	Next
	For Each V As Object In TitleLabels.Values
		ApplyLabelFont(V, False)
	Next
	For Each V As Object In SliderLabels.Values
		ApplyLabelFont(V, False)
	Next
	#Else If B4A
	ApplyViewFont(TitleLabel, False)
	ApplyViewFont(StatusLabel, False)
	For Each V As Object In SectionLabels.Values
		ApplyViewFont(V, False)
	Next
	For Each V As Object In TitleLabels.Values
		ApplyViewFont(V, False)
	Next
	For Each V As Object In SliderLabels.Values
		ApplyViewFont(V, False)
	Next
	For Each V As Object In Controls.Values
		ApplyViewFont(V, False)
	Next
	#End If
	#If B4J Or B4A
	ApplyButtonFont(SaveButton)
	ApplyButtonFont(CancelButton)
	ApplyButtonFont(ResetButton)
	ApplyButtonFont(LanguageButton)
	ApplyButtonFont(ThemeButton)
	#End If
End Sub

#If B4J
Private Sub ShowB4J As Boolean
	Dim PreferenceCount As Int = Model.GetPreferenceIds.Size
	Dim SectionCount As Int = Model.GetSections.Size
	Dim MultilineCount As Int = 0
	Dim MultichoiceCount As Int = 0
	For Each Id As String In Model.GetPreferenceIds
		Dim Preference As Map = Model.GetPreference(Id)
		If Preference.Get("type") = "multiline" Then MultilineCount = MultilineCount + 1
		If Preference.Get("type") = "multichoice" Then MultichoiceCount = MultichoiceCount + 1
	Next
	Dim Height As Int = Min(600, Max(380, 220 + PreferenceCount * 56 + SectionCount * 36 + MultilineCount * 52 + MultichoiceCount * 62))
	DialogHeight = Height
	DialogForm.Initialize("dlg", ContentWidth + 40, Height)
	DialogForm.Title = Localization.Text(Model.GetTitleKey)
	DialogForm.SetOwner(OwnerForm)
	DialogForm.Resizable = False
	If Theme.DialogCornerRadius > 0 Then
		DialogForm.SetFormStyle("TRANSPARENT")
	Else
		DialogForm.SetFormStyle("UNDECORATED")
	End If
	DialogForm.Stylesheets.Add(File.GetUri(File.DirAssets, "prefs.css"))
	DialogForm.RootPane.StyleClasses.Add("prefs-surface")
	ApplyTheme
	Dim HeaderH As Int = 44
	HeaderPanel = xui.CreatePanel("")
	DialogForm.RootPane.AddNode(HeaderPanel, 0, 0, ContentWidth + 40, HeaderH)
	ApplyHeaderStyle
	HeaderTitle.Initialize("")
	HeaderTitle.Text = Localization.Text(Model.GetTitleKey)
	HeaderTitle.TextColor = fx.Colors.From32Bit(Theme.HeaderTextColor)
	HeaderTitle.Font = fx.CreateFont("System", 15, True, False)
	DialogForm.RootPane.AddNode(HeaderTitle, 12, 8, ContentWidth - 70, 28)
	HeaderClose.Initialize("dlg")
	HeaderClose.StyleClasses.Add("prefs-header-close")
	HeaderClose.Text = Theme.HeaderCloseText
	HeaderClose.Tag = "headerclose"
	HeaderClose.Style = HeaderCloseCss
		Dim CHJo As JavaObject = HeaderClose
	Dim HIn As Object = CHJo.CreateEvent("javafx.event.EventHandler", "HeaderHoverIn", Null)
	Dim HOut As Object = CHJo.CreateEvent("javafx.event.EventHandler", "HeaderHoverOut", Null)
	Dim HMEv As JavaObject
	HMEv.InitializeStatic("javafx.scene.input.MouseEvent")
	CHJo.RunMethod("addEventHandler", Array(HMEv.GetField("MOUSE_ENTERED"), HIn))
	CHJo.RunMethod("addEventHandler", Array(HMEv.GetField("MOUSE_EXITED"), HOut))
	Dim CloseSize As Int = Max(32, Theme.HeaderCloseFontSize + 12)
	DialogForm.RootPane.AddNode(HeaderClose, ContentWidth + 40 - CloseSize - 8, 6, CloseSize, CloseSize)
	AttachFocus(HeaderClose)
	Dim HJo As JavaObject = DialogForm.RootPane
	Dim HPress As Object = HJo.CreateEvent("javafx.event.EventHandler", "HeaderPressed", Null)
	Dim HDrag As Object = HJo.CreateEvent("javafx.event.EventHandler", "HeaderDragged", Null)
	Dim MEv As JavaObject
	MEv.InitializeStatic("javafx.scene.input.MouseEvent")
	HJo.RunMethod("addEventFilter", Array(MEv.GetField("MOUSE_PRESSED"), HPress))
	HJo.RunMethod("addEventFilter", Array(MEv.GetField("MOUSE_DRAGGED"), HDrag))
	Dim HRel As Object = HJo.CreateEvent("javafx.event.EventHandler", "HeaderReleased", Null)
	HJo.RunMethod("addEventFilter", Array(MEv.GetField("MOUSE_RELEASED"), HRel))
	Dim InnerPane As Pane
	InnerPane.Initialize("dlg")
	ContentPane = InnerPane
	DialogScroll.Initialize("dlg")
	DialogScroll.FitToWidth = True
	DialogScroll.InnerNode = ContentPane
	DialogScroll.Style = "-fx-background-color: transparent; -fx-background: transparent;"
	DialogForm.RootPane.AddNode(DialogScroll, 0, HeaderH, -1, Height - HeaderH - 92)
	DialogForm.RootPane.SetAnchors(DialogScroll, 0, HeaderH, 0, 92)
	For Each Section As Map In Model.GetSections
		Dim SectionTitle As Label
		SectionTitle.Initialize("")
		SectionTitle.Text = Localization.Text(Section.Get("titleKey"))
		SectionTitle.TextColor = fx.Colors.From32Bit(Theme.SecondaryTextColor)
		ContentPane.AddView(SectionTitle, 24, RowTop, ContentWidth - 48, 28)
		SectionLabels.Put(Section.Get("id"), SectionTitle)
		RowTop = RowTop + Theme.SectionSpacing + 12
		Dim Items As List = Section.Get("preferences")
		For Each Pref As Map In Items
			AddPreference(Pref)
		Next
		RowTop = RowTop + 6
	Next
	ContentPane.As(Pane).PrefWidth = ContentWidth
	ContentPane.As(Pane).PrefHeight = RowTop + 20
	StatusLabel.Initialize("")
	StatusLabel.TextColor = fx.Colors.From32Bit(Theme.ErrorTextColor)
	DialogForm.RootPane.AddNode(StatusLabel, 34, Height - 90, ContentWidth - 30, 24)
	DialogForm.RootPane.SetAnchors(StatusLabel, 34, -1, -1, 66)
	LanguageButton.Initialize("dlg")
	LanguageButton.Text = Localization.Text("ui.language")
	LanguageButton.TextColor = fx.Colors.From32Bit(Theme.AccentColor)
	DialogForm.RootPane.AddNode(LanguageButton, 30, Height - 60, 110, 34)
	DialogForm.RootPane.SetAnchors(LanguageButton, 30, -1, -1, 26)
  AttachFocus(LanguageButton)
	ThemeButton.Initialize("dlg")
	ThemeButton.Text = Localization.Text("ui.theme")
	ThemeButton.TextColor = fx.Colors.From32Bit(Theme.AccentColor)
	DialogForm.RootPane.AddNode(ThemeButton, 146, Height - 60, 100, 34)
	DialogForm.RootPane.SetAnchors(ThemeButton, 146, -1, -1, 26)
  AttachFocus(ThemeButton)
	ResetButton.Initialize("dlg")
	ResetButton.Text = Localization.Text("ui.reset")
	DialogForm.RootPane.AddNode(ResetButton, 390, Height - 60, 90, 34)
	DialogForm.RootPane.SetAnchors(ResetButton, 390, -1, -1, 26)
  AttachFocus(ResetButton)
	CancelButton.Initialize("dlg")
	CancelButton.Text = Localization.Text("ui.cancel")
	DialogForm.RootPane.AddNode(CancelButton, 500, Height - 60, 90, 34)
	DialogForm.RootPane.SetAnchors(CancelButton, 500, -1, -1, 26)
  AttachFocus(CancelButton)
	SaveButton.Initialize("dlg")
	SaveButton.Text = Localization.Text("ui.save")
	DialogForm.RootPane.AddNode(SaveButton, 610, Height - 60, 110, 34)
	DialogForm.RootPane.SetAnchors(SaveButton, 610, -1, -1, 26)
  AttachFocus(SaveButton)
	RefreshButtons
	If BuildError <> "" Then
		StatusLabel.Text = BuildError
		StatusLabel.TextColor = fx.Colors.From32Bit(Theme.ErrorTextColor)
	End If
	AttachEscHandler
	ApplyUiFonts
	RaiseDialogReady
	Showing = True
	DialogForm.ShowAndWait
	Showing = False
	If Saved = False Then Controller.CancelDraft
	DisposeCustomHandles
	Return Saved
End Sub
#End If

#If B4A
Private Sub ShowB4A As Boolean
	FilePicker.Initialize("prefscc")
	PendingFileId = ""
	PendingCopy = False
	PendingDirId = ""
	OverlayPanel.Initialize("")
	OverlayPanel.Color = Colors.ARGB(150, 0, 0, 0)
	' Buttons carry a Material elevation; raise the overlay above them so it is
	' not painted underneath elevated siblings.
	OverlayPanel.Elevation = 100dip
	' %x/%y are not usable in a code-only class (no designer layout sets the
	' module reference size), so derive the overlay from its host. Prefer the
	' caller-supplied host (already inset below the title bar); fall back to the
	' Activity when none was provided.
	Dim ViewWidth As Int
	Dim ViewHeight As Int
	If OverlayHost.IsInitialized Then
		ViewWidth = OverlayHost.Width
		ViewHeight = OverlayHost.Height
		OverlayHost.AddView(OverlayPanel, 0, 0, ViewWidth, ViewHeight)
		Dim OverlayView As B4XView = OverlayPanel
		OverlayView.BringToFront
	Else
		ViewWidth = OwnerForm.Width
		ViewHeight = OwnerForm.Height
		OwnerForm.AddView(OverlayPanel, 0, 0, ViewWidth, ViewHeight)
	End If
	Dim CardLeft As Int = 20dip
	Dim CardTop As Int = 30dip
	CardWidth = ViewWidth - 2 * CardLeft
	CardHeight = ViewHeight - 2 * CardTop
	Card.Initialize("")
	OverlayPanel.AddView(Card, CardLeft, CardTop, CardWidth, CardHeight)
	Card.Color = Theme.BackgroundColor
	TitleLabel.Initialize("")
	TitleLabel.Text = Localization.Text(Model.GetTitleKey)
	TitleLabel.TextSize = 20
	TitleLabel.TextColor = Theme.TextColor
	Card.AddView(TitleLabel, 16dip, 12dip, CardWidth - 32dip, 40dip)
	Dim ButtonHeight As Int = 52dip
	Dim FormTop As Int = 60dip
	Form.Initialize(100dip)
	Card.AddView(Form, 0, FormTop, CardWidth, CardHeight - FormTop - ButtonHeight - 12dip)
	Dim InnerWidth As Int = CardWidth - 32dip
	For Each Section As Object In Model.GetSections
		Dim SectionMap As Map = Section
		Dim SectionTitle As Label
		SectionTitle.Initialize("")
		SectionTitle.Text = Localization.Text(SectionMap.Get("titleKey"))
		SectionTitle.TextSize = 18
		SectionTitle.TextColor = Theme.SecondaryTextColor
		Form.Panel.AddView(SectionTitle, 16dip, RowTop, InnerWidth, 28dip)
		SectionLabels.Put(SectionMap.Get("id"), SectionTitle)
		RowTop = RowTop + 36dip
		Dim Items As List = SectionMap.Get("preferences")
		For Each PrefObject As Object In Items
			Dim Pref As Map = PrefObject
			AddPreference(Pref)
		Next
		RowTop = RowTop + 8dip
	Next
	StatusLabel.Initialize("")
	StatusLabel.Text = BuildError
	StatusLabel.TextSize = 14
	StatusLabel.TextColor = Theme.ErrorTextColor
	Form.Panel.AddView(StatusLabel, 16dip, RowTop, InnerWidth, 30dip)
	RowTop = RowTop + 38dip
	Form.Panel.Height = RowTop
	Dim ButtonTop As Int = CardHeight - ButtonHeight - 8dip
	LanguageButton.Initialize("dlg")
	LanguageButton.Tag = "language"
	Card.AddView(LanguageButton, 12dip, ButtonTop, 120dip, ButtonHeight - 8dip)
	ThemeButton.Initialize("dlg")
	ThemeButton.Tag = "theme"
	Card.AddView(ThemeButton, 140dip, ButtonTop, 120dip, ButtonHeight - 8dip)
	ResetButton.Initialize("dlg")
	ResetButton.Tag = "reset"
	Card.AddView(ResetButton, CardWidth - 12dip - 96dip - 8dip - 96dip - 8dip - 120dip, ButtonTop, 120dip, ButtonHeight - 8dip)
	CancelButton.Initialize("dlg")
	CancelButton.Tag = "cancel"
	Card.AddView(CancelButton, CardWidth - 12dip - 96dip - 8dip - 96dip, ButtonTop, 96dip, ButtonHeight - 8dip)
	SaveButton.Initialize("dlg")
	SaveButton.Tag = "save"
	Card.AddView(SaveButton, CardWidth - 12dip - 96dip, ButtonTop, 96dip, ButtonHeight - 8dip)
	RefreshButtons
	ApplyThemeB4A
	ApplyUiFonts
	Showing = True
	RaiseDialogReady
	Return True
End Sub
#End If

Private Sub AddPreference (Pref As Map)
	Dim Id As String = Pref.Get("id")
	Dim TypeName As String = Pref.Get("type")
	#If B4J
	If TypeName = "label" Then
		Dim InfoLabel As Label
		InfoLabel.Initialize("")
		Dim InfoKey As String = Pref.Get("titleKey")
		If Pref.ContainsKey("descriptionKey") Then InfoKey = Pref.Get("descriptionKey")
		InfoLabel.Text = Localization.Text(InfoKey)
		InfoLabel.TextColor = fx.Colors.From32Bit(Theme.SecondaryTextColor)
		ContentPane.AddView(InfoLabel, 34, RowTop + 4, ContentWidth - 60, 30)
		TitleLabels.Put(Id, InfoLabel)
	Else If TypeName = "action" Then
		Dim ActionButton As Button
		ActionButton.Initialize("prefsAction")
		ActionButton.Tag = Id
		ActionButton.Text = Localization.Text(Pref.Get("titleKey"))
		ActionButton.Style = "-fx-background-color: " & ColorCss(Theme.AccentColor) & "; -fx-text-fill: " & ColorCss(Theme.PrimaryButtonTextColor) & "; -fx-focus-color: " & FocusColorCss & "; -fx-faint-focus-color: " & FaintFocusCss & ";"
		ContentPane.AddView(ActionButton, InputLeft, RowTop, 260, 34)
      AttachFocus(ActionButton)
		ActionButtons.Put(Id, ActionButton)
	Else If TypeName = "switch" Then
		Dim Lbl As Label
		Lbl.Initialize("")
		Lbl.Text = Localization.Text(Pref.Get("titleKey"))
		Lbl.TextColor = fx.Colors.From32Bit(Theme.TextColor)
		ContentPane.AddView(Lbl, 34, RowTop + 4, 220, 28)
		Dim Host As B4XView = xui.CreatePanel("")
		ContentPane.AddView(Host, 236, RowTop + 2, 56, 32)
		Dim Tr As B4XView = xui.CreatePanel("")
		Host.AddView(Tr, 6, 5, 44, 22)
		Dim Kn As B4XView = xui.CreatePanel("")
		Host.AddView(Kn, 10, 8, 16, 16)
		Dim Overlay As Button
		Overlay.Initialize("dlg")
		Overlay.Tag = "switch|" & Id
		Overlay.Text = ""
		Overlay.Style = "-fx-background-color: transparent; -fx-border-color: transparent;"
		If Theme.FocusRingVisible = False Or Theme.SwitchFocusRingVisible = False Then Overlay.Style = Overlay.Style & " -fx-focus-color: transparent; -fx-faint-focus-color: transparent;"
		Host.AddView(Overlay, 0, 0, 56, 32)
		Controls.Put(Id, Overlay)
		TitleLabels.Put(Id, Lbl)
		SwitchHosts.Put(Id, Host)
		SwitchTracks.Put(Id, Tr)
		SwitchKnobs.Put(Id, Kn)
		SetSwitchValue(Id, Controller.GetValue(Id))
		AttachFocus(Overlay)
	Else If TypeName = "checkbox" Then
		Dim Check As CheckBox
		Check.Initialize("dlg")
		Check.Text = Localization.Text(Pref.Get("titleKey"))
		Check.TextColor = fx.Colors.From32Bit(Theme.TextColor)
		Check.Style = "-fx-accent: " & ColorCss(Theme.AccentColor) & "; -fx-focus-color: " & CheckboxFocusColorCss & "; -fx-faint-focus-color: " & CheckboxFaintFocusCss & ";"
		Check.Checked = Controller.GetValue(Id)
		ContentPane.AddView(Check, 34, RowTop, ContentWidth - 80, 34)
		Controls.Put(Id, Check)
		TitleLabels.Put(Id, Check)
		AttachFocus(Check)
	Else
		Dim Title As Label
		Title.Initialize("")
		Title.Text = Localization.Text(Pref.Get("titleKey"))
		Title.TextColor = fx.Colors.From32Bit(Theme.TextColor)
		ContentPane.AddView(Title, 34, RowTop + 4, 240, 28)
		TitleLabels.Put(Id, Title)
		If TypeName = "text" Or TypeName = "number" Or TypeName = "password" Or TypeName = "time" Or TypeName = "datetime" Then
			Dim Input As TextField
			If TypeName = "password" Then
				Input.InitializePassword("dlg")
			Else
				Input.Initialize("dlg")
			End If
			Input.Text = "" & Controller.GetValue(Id)
			If TypeName = "time" Then Input.PromptText = Localization.Text("format.time")
			If TypeName = "datetime" Then Input.PromptText = Localization.Text("format.datetime")
			If TypeName = "password" Then
				Input.Style = PasswordInputCss
			Else
				Input.Style = InputCss
			End If
			Dim InputWidth As Int = ContentWidth - 40 - InputLeft
			ContentPane.AddView(Input, InputLeft, RowTop, InputWidth, 34)
      AttachFocus(Input)
			Controls.Put(Id, Input)
			If TypeName = "password" Then
				Dim PlainInput As TextField
				PlainInput.Initialize("dlg")
				PlainInput.Text = Input.Text
				PlainInput.Style = PasswordInputCss
				PlainInput.Visible = False
				ContentPane.AddView(PlainInput, InputLeft, RowTop, InputWidth, 34)
				AttachFocus(PlainInput)
				RevealedFields.Put(Id, PlainInput)
				Dim RevealIcon As Button
				RevealIcon.Initialize("prefsReveal")
				RevealIcon.Tag = Id
				RevealIcon.Text = RevealIconGlyph(False)
				RevealIcon.TooltipText = RevealIconHint(False)
				RevealIcon.Style = RevealIconCss
				RevealIcon.TextColor = fx.Colors.From32Bit(Theme.SecondaryTextColor)
				Dim RevealView As B4XView = RevealIcon
				RevealView.Font = xui.CreateMaterialIcons(18)
				RevealView.SetTextAlignment("CENTER", "CENTER")
				ContentPane.AddView(RevealIcon, InputLeft + InputWidth - 32, RowTop + 2, 30, 30)
				AttachFocus(RevealIcon)
				RevealIcons.Put(Id, RevealIcon)
				PasswordRevealed.Put(Id, False)
			End If
		Else If TypeName = "multiline" Then
			Dim MultilineInput As TextArea
			MultilineInput.Initialize("dlg")
			MultilineInput.Text = "" & Controller.GetValue(Id)
			MultilineInput.WrapText = True
			MultilineInput.Style = InputCss
			ContentPane.AddView(MultilineInput, InputLeft, RowTop, ContentWidth - 40 - InputLeft, 76)
      AttachFocus(MultilineInput)
			Controls.Put(Id, MultilineInput)
			RowTop = RowTop + 42
		Else If TypeName = "multichoice" Then
			Dim Multi As ListView
			Multi.Initialize("")
			Multi.MultipleSelection = True
			Multi.Style = InputCss
			Dim PrefOptions As Map = Pref.Get("options")
			Dim MultiItems As List = PrefOptions.Get("items")
			Dim SelectedIndices As List
			SelectedIndices.Initialize
			Dim SelectedValues As List = Controller.GetValue(Id)
			For I = 0 To MultiItems.Size - 1
				Dim Item As Map = MultiItems.Get(I)
				Multi.Items.Add(Localization.Text(Item.Get("titleKey")))
				Dim ItemValue As String = Item.Get("value")
				For Each SelectedValueObject As Object In SelectedValues
					Dim SelectedValue As String = SelectedValueObject
					If SelectedValue = ItemValue Then SelectedIndices.Add(I)
				Next
			Next
			Multi.SetSelectedIndices(SelectedIndices)
			ContentPane.AddView(Multi, InputLeft, RowTop, ContentWidth - 40 - InputLeft, 90)
      AttachFocus(Multi)
			Controls.Put(Id, Multi)
			RowTop = RowTop + 56
		Else If TypeName = "date" Then
			Dim DateInput As DatePicker
			DateInput.Initialize("")
			DateInput.DateFormat = "yyyy-MM-dd"
			DateInput.DateTicks = IsoToTicks(Controller.GetValue(Id))
			DateInput.Style = DateInputCss
			ContentPane.AddView(DateInput, InputLeft, RowTop, 260, 34)
      AttachFocus(DateInput)
			Controls.Put(Id, DateInput)
		Else If TypeName = "slider" Then
			Dim ValueSlider As Slider
			ValueSlider.Initialize("dlg")
			ValueSlider.Tag = Id
			Dim SliderOptions As Map
			SliderOptions.Initialize
			If Pref.ContainsKey("options") Then SliderOptions = Pref.Get("options")
			If SliderOptions.ContainsKey("min") Then ValueSlider.MinValue = SliderOptions.Get("min") Else ValueSlider.MinValue = 0
			If SliderOptions.ContainsKey("max") Then ValueSlider.MaxValue = SliderOptions.Get("max") Else ValueSlider.MaxValue = 100
			ValueSlider.Value = Controller.GetValue(Id)
			ValueSlider.Style = SliderCss
			ContentPane.AddView(ValueSlider, InputLeft, RowTop, 380, 34)
      AttachFocus(ValueSlider)
			Controls.Put(Id, ValueSlider)
			Dim SliderValueLabel As Label
			SliderValueLabel.Initialize("")
			SliderValueLabel.Text = "" & ValueSlider.Value
			SliderValueLabel.TextColor = fx.Colors.From32Bit(Theme.TextColor)
			ContentPane.AddView(SliderValueLabel, InputLeft + 390, RowTop + 4, 70, 28)
			SliderLabels.Put(Id, SliderValueLabel)
		Else If TypeName = "choice" Then
			Dim Choice As ComboBox
			Choice.Initialize("dlg")
			Choice.Style = InputCss
			Dim PrefOptions As Map = Pref.Get("options")
			Dim ChoiceItems As List = PrefOptions.Get("items")
			Dim Selected As Int = -1
			For I = 0 To ChoiceItems.Size - 1
				Dim Item As Map = ChoiceItems.Get(I)
				Choice.Items.Add(Localization.Text(Item.Get("titleKey")))
				If Item.Get("value") = Controller.GetValue(Id) Then Selected = I
			Next
		If ChoiceItems.Size > 0 Then
			If ChoiceSearch.IsInitialized = False Then ChoiceSearch.Initialize
			ChoiceSearch.Put(Id, True)
			Dim Jo As JavaObject = Choice
			Jo.RunMethod("setEditable", Array(True))
			Jo.RunMethod("setUserData", Array(Id))
			Dim Ed As JavaObject = Jo.RunMethod("getEditor", Null)
			Ed.RunMethod("setUserData", Array(Id))
			Dim KeyH As Object = Ed.CreateEvent("javafx.event.EventHandler", "ChoiceKey", Null)
			Dim KEv As JavaObject
			KEv.InitializeStatic("javafx.scene.input.KeyEvent")
			Ed.RunMethod("addEventHandler", Array(KEv.GetField("KEY_RELEASED"), KeyH))
		End If
			Choice.SelectedIndex = Selected
			ContentPane.AddView(Choice, InputLeft, RowTop, ContentWidth - 40 - InputLeft, 34)
      AttachFocus(Choice)
			Controls.Put(Id, Choice)
		Else If TypeName = "file" Or TypeName = "directory" Then
			Dim PathField As TextField
			PathField.Initialize("dlg")
			PathField.Text = "" & Controller.GetValue(Id)
			PathField.Style = InputCss
			ContentPane.AddView(PathField, InputLeft, RowTop, ContentWidth - 40 - InputLeft - 184, 34)
      AttachFocus(PathField)
			Controls.Put(Id, PathField)
			Dim BrowseButton As Button
			BrowseButton.Initialize("dlg")
			BrowseButton.Text = Localization.Text("ui.browse")
			BrowseButton.Tag = "browse|" & Id
			BrowseButton.Style = SecondaryButtonCss
			ContentPane.AddView(BrowseButton, ContentWidth - 40 - 176, RowTop, 84, 34)
      AttachFocus(BrowseButton)
			BrowseButtons.Put(Id, BrowseButton)
			If HasAllowClear(Pref) Then
				Dim ClearButton As Button
				ClearButton.Initialize("dlg")
				ClearButton.Text = Localization.Text("ui.clear")
				ClearButton.Tag = "clear|" & Id
				ClearButton.Style = SecondaryButtonCss
				ContentPane.AddView(ClearButton, ContentWidth - 40 - 84, RowTop, 84, 34)
      AttachFocus(ClearButton)
				ClearButtons.Put(Id, ClearButton)
			End If
		Else If TypeName = "custom" Then
			AddCustomPreference(Pref)
		End If
	End If
	#Else If B4A
	Dim InnerWidth As Int = CardWidth - 32dip
	If TypeName = "label" Then
		Dim InfoKey As String = Pref.Get("titleKey")
		If Pref.ContainsKey("descriptionKey") Then InfoKey = Pref.Get("descriptionKey")
		Dim InfoLabel As Label
		InfoLabel.Initialize("")
		InfoLabel.Text = Localization.Text(InfoKey)
		InfoLabel.TextSize = 14
		InfoLabel.TextColor = Theme.SecondaryTextColor
		Form.Panel.AddView(InfoLabel, 16dip, RowTop, InnerWidth, 30dip)
		TitleLabels.Put(Id, InfoLabel)
		RowTop = RowTop + 38dip
	Else If TypeName = "action" Then
		Dim ActionButton As Button
		ActionButton.Initialize("prefsAction")
		ActionButton.Tag = Id
		ActionButton.Text = Localization.Text(Pref.Get("titleKey"))
		ActionButton.TextSize = 16
		Form.Panel.AddView(ActionButton, 16dip, RowTop, InnerWidth, 52dip)
		ActionButtons.Put(Id, ActionButton)
		RowTop = RowTop + 60dip
	Else If TypeName = "switch" Then
		Dim SwitchTitle As Label
		SwitchTitle.Initialize("")
		SwitchTitle.Text = Localization.Text(Pref.Get("titleKey"))
		SwitchTitle.TextSize = 16
		SwitchTitle.Gravity = Gravity.CENTER_VERTICAL
		Form.Panel.AddView(SwitchTitle, 16dip, RowTop, InnerWidth - 64dip, 52dip)
		Dim SwitchHost As B4XView = xui.CreatePanel("")
		SwitchHost.Color = Colors.Transparent
		Form.Panel.AddView(SwitchHost, 16dip + InnerWidth - 56dip, RowTop + 10dip, 56dip, 32dip)
		Dim SwitchTrack As B4XView = xui.CreatePanel("")
		SwitchHost.AddView(SwitchTrack, 6dip, 5dip, 44dip, 22dip)
		Dim SwitchKnob As B4XView = xui.CreatePanel("")
		SwitchHost.AddView(SwitchKnob, 10dip, 8dip, 16dip, 16dip)
		Dim SwitchOverlay As Button
		SwitchOverlay.Initialize("dlg")
		SwitchOverlay.Tag = "switch|" & Id
		SwitchOverlay.Text = ""
		Dim SwitchOverlayView As B4XView = SwitchOverlay
		SwitchOverlayView.SetColorAndBorder(Colors.Transparent, 0, 0, 0)
		Try
			Dim SwitchJo As JavaObject = SwitchOverlay
			Dim SwitchElevation As Float
			SwitchElevation = 0
			SwitchJo.RunMethod("setElevation", Array(SwitchElevation))
		Catch
			Log("SwitchOverlay elevation: " & LastException.Message)
		End Try
		SwitchHost.AddView(SwitchOverlay, 0, 0, 56dip, 32dip)
		Controls.Put(Id, SwitchOverlay)
		TitleLabels.Put(Id, SwitchTitle)
		SwitchHosts.Put(Id, SwitchHost)
		SwitchTracks.Put(Id, SwitchTrack)
		SwitchKnobs.Put(Id, SwitchKnob)
		SetSwitchValue(Id, Controller.GetValue(Id))
		RowTop = RowTop + 60dip
	Else If TypeName = "checkbox" Then
		Dim Check As CheckBox
		Check.Initialize("")
		Check.Text = Localization.Text(Pref.Get("titleKey"))
		Check.TextSize = 16
		Check.Checked = Controller.GetValue(Id)
		Form.Panel.AddView(Check, 16dip, RowTop, InnerWidth, 52dip)
		Controls.Put(Id, Check)
		TitleLabels.Put(Id, Check)
		RowTop = RowTop + 60dip
	Else
		Dim Title As Label
		Title.Initialize("")
		Title.Text = Localization.Text(Pref.Get("titleKey"))
		Title.TextSize = 16
		Form.Panel.AddView(Title, 16dip, RowTop, InnerWidth, 26dip)
		TitleLabels.Put(Id, Title)
		RowTop = RowTop + 30dip
		If TypeName = "text" Or TypeName = "number" Or TypeName = "password" Or TypeName = "time" Or TypeName = "datetime" Then
			Dim Input As EditText
			Input.Initialize("")
			Input.TextSize = 16
			Input.SingleLine = True
			If TypeName = "password" Then Input.PasswordMode = True
			If TypeName = "number" Then Input.InputType = Input.INPUT_TYPE_DECIMAL_NUMBERS
			If TypeName = "time" Then Input.Hint = Localization.Text("format.time")
			If TypeName = "datetime" Then Input.Hint = Localization.Text("format.datetime")
			Input.Text = "" & Controller.GetValue(Id)
			Dim InputWidth As Int = InnerWidth
			Form.Panel.AddView(Input, 16dip, RowTop, InputWidth, 52dip)
			Controls.Put(Id, Input)
			If TypeName = "password" Then
				PadPasswordInput(Input)
				Dim RevealIcon As Button
				RevealIcon.Initialize("prefsReveal")
				RevealIcon.Tag = Id
				RevealIcon.Text = RevealIconGlyph(False)
				RevealIcon.TextSize = 20
				RevealIcon.Typeface = Typeface.MATERIALICONS
				RevealIcon.Gravity = Gravity.CENTER
				RevealIcon.TextColor = Theme.TextColor
				Dim RevealView As B4XView = RevealIcon
				RevealView.SetColorAndBorder(Colors.Transparent, 0, 0, 0)
				Try
					Dim RevealJo As JavaObject = RevealIcon
					Dim ZeroElevation As Float
					ZeroElevation = 0
					RevealJo.RunMethod("setElevation", Array(ZeroElevation))
				Catch
					Log("RevealIcon elevation: " & LastException.Message)
				End Try
				Form.Panel.AddView(RevealIcon, 16dip + InnerWidth - 48dip, RowTop + 4dip, 44dip, 44dip)
				RevealIcons.Put(Id, RevealIcon)
				PasswordRevealed.Put(Id, False)
			End If
			RowTop = RowTop + 60dip
		Else If TypeName = "multiline" Then
			Dim MultilineInput As EditText
			MultilineInput.Initialize("")
			MultilineInput.TextSize = 16
			MultilineInput.SingleLine = False
			MultilineInput.Text = "" & Controller.GetValue(Id)
			Form.Panel.AddView(MultilineInput, 16dip, RowTop, InnerWidth, 120dip)
			Controls.Put(Id, MultilineInput)
			RowTop = RowTop + 128dip
		Else If TypeName = "multichoice" Then
			Dim MultiOptions As Map = Pref.Get("options")
			Dim MultiItems As List = MultiOptions.Get("items")
			Dim SelectedValues As List = Controller.GetValue(Id)
			Dim Checks As List
			Checks.Initialize
			Dim ItemValues As List
			ItemValues.Initialize
			For I = 0 To MultiItems.Size - 1
				Dim MultiItem As Map = MultiItems.Get(I)
				Dim Box As CheckBox
				Box.Initialize("")
				Box.Text = Localization.Text(MultiItem.Get("titleKey"))
				Box.TextSize = 16
				Dim ItemValue As String = MultiItem.Get("value")
				ItemValues.Add(ItemValue)
				For Each SelectedObject As Object In SelectedValues
					Dim SelectedValue As String = SelectedObject
					If ItemValue = SelectedValue Then Box.Checked = True
				Next
				Form.Panel.AddView(Box, 16dip, RowTop, InnerWidth, 44dip)
				RowTop = RowTop + 48dip
				Checks.Add(Box)
			Next
			Controls.Put(Id, Checks)
			MultiValues.Put(Id, ItemValues)
			RowTop = RowTop + 8dip
		Else If TypeName = "date" Then
			Dim DateInput As EditText
			DateInput.Initialize("")
			DateInput.TextSize = 16
			DateInput.SingleLine = True
			DateInput.Hint = "yyyy-MM-dd"
			DateInput.Text = "" & Controller.GetValue(Id)
			Form.Panel.AddView(DateInput, 16dip, RowTop, InnerWidth, 52dip)
			Controls.Put(Id, DateInput)
			RowTop = RowTop + 60dip
		Else If TypeName = "choice" Then
			Dim PrefOptions As Map = Pref.Get("options")
			Dim ChoiceItems As List = PrefOptions.Get("items")
			Dim Selector As Spinner
			Selector.Initialize("")
			Dim Selected As Int = -1
			For I = 0 To ChoiceItems.Size - 1
				Dim Item As Map = ChoiceItems.Get(I)
				Selector.Add(Localization.Text(Item.Get("titleKey")))
				If Item.Get("value") = Controller.GetValue(Id) Then Selected = I
			Next
			Selector.SelectedIndex = Selected
			Form.Panel.AddView(Selector, 16dip, RowTop, InnerWidth, 52dip)
			Controls.Put(Id, Selector)
			RowTop = RowTop + 60dip
		Else If TypeName = "slider" Then
			Dim SliderOptions As Map
			SliderOptions.Initialize
			If Pref.ContainsKey("options") Then SliderOptions = Pref.Get("options")
			Dim Minimum As Double = 0
			Dim Maximum As Double = 100
			If SliderOptions.ContainsKey("min") Then Minimum = SliderOptions.Get("min")
			If SliderOptions.ContainsKey("max") Then Maximum = SliderOptions.Get("max")
			SliderMin.Put(Id, Minimum)
			SliderMax.Put(Id, Maximum)
			Dim Bar As SeekBar
			Bar.Initialize("prefsseek")
			Bar.Tag = Id
			Bar.Max = 1000
			Bar.Value = SliderToPosition(Controller.GetValue(Id), Minimum, Maximum)
			Form.Panel.AddView(Bar, 16dip, RowTop, InnerWidth - 80dip, 52dip)
			Dim ValueLabel As Label
			ValueLabel.Initialize("")
			ValueLabel.TextSize = 14
			ValueLabel.Text = Controller.GetValue(Id)
			Form.Panel.AddView(ValueLabel, 16dip + InnerWidth - 74dip, RowTop + 12dip, 70dip, 28dip)
			SliderLabels.Put(Id, ValueLabel)
			Controls.Put(Id, Bar)
			RowTop = RowTop + 60dip
		Else If TypeName = "file" Or TypeName = "directory" Then
			Dim PathField As EditText
			PathField.Initialize("")
			PathField.TextSize = 14
			PathField.SingleLine = True
			PathField.Enabled = False
			PathField.Text = "" & Controller.GetValue(Id)
			Form.Panel.AddView(PathField, 16dip, RowTop, InnerWidth - 130dip, 52dip)
			Controls.Put(Id, PathField)
			Dim BrowseButton As Button
			BrowseButton.Initialize("prefsbrowse")
			BrowseButton.Tag = Id
			BrowseButton.Text = Localization.Text("ui.browse")
			BrowseButton.TextSize = 16
			Form.Panel.AddView(BrowseButton, 16dip + InnerWidth - 120dip, RowTop, 120dip, 52dip)
			BrowseButtons.Put(Id, BrowseButton)
			RowTop = RowTop + 60dip
		Else If TypeName = "custom" Then
			AddCustomPreference(Pref)
		End If
	End If
	#End If
	ControlTypes.Put(Id, TypeName)
	#If B4J
	RowTop = RowTop + Theme.RowSpacing + 30
	#End If
	#If B4J
	If Pref.ContainsKey("required") Then
		If Pref.Get("required") = True Then
			Dim TNode As Object = TitleLabels.Get(Id)
			If TNode Is Label Then
				Dim TL As Label = TNode
				TL.Text = TL.Text & " *"
			Else If TNode Is CheckBox Then
				Dim TC As CheckBox = TNode
				TC.Text = TC.Text & " *"
			End If
		End If
	End If
	#End If
End Sub

Private Sub AddCustomPreference (Pref As Map)
	Dim Id As String = Pref.Get("id")
	Dim Entry As Map = CustomEntry(Pref)
	If Entry = Null Then
		BuildError = "No custom renderer registered for preference " & Id
		Log(BuildError)
		Dim ErrorLabel As Label
		ErrorLabel.Initialize("")
		ErrorLabel.Text = BuildError
		#If B4J
		ErrorLabel.TextColor = fx.Colors.From32Bit(Theme.ErrorTextColor)
		ContentPane.AddView(ErrorLabel, InputLeft, RowTop, ContentWidth - 40 - InputLeft, 34)
		#Else If B4A
		ErrorLabel.TextSize = 14
		ErrorLabel.TextColor = Theme.ErrorTextColor
		Dim InnerWidth As Int = CardWidth - 32dip
		Form.Panel.AddView(ErrorLabel, 16dip, RowTop, InnerWidth, 52dip)
		RowTop = RowTop + 60dip
		#End If
		Return
	End If
	Dim CustomHeight As Int = 56
	If Pref.ContainsKey("options") Then
		Dim CustomOptions As Map = Pref.Get("options")
		If CustomOptions.ContainsKey("height") Then CustomHeight = CustomOptions.Get("height")
	End If
	#If B4A
	If CustomHeight < 44 Then CustomHeight = 44
	CustomHeight = DipToCurrent(CustomHeight)
	#Else
	If CustomHeight < 34 Then CustomHeight = 34
	#End If
	Dim Args As Map
	Args.Initialize
	#If B4J
	Args.Put("parent", ContentPane)
	Args.Put("left", InputLeft)
	Args.Put("top", RowTop)
	Args.Put("width", ContentWidth - 40 - InputLeft)
	#Else If B4A
	Args.Put("parent", Form.Panel)
	Args.Put("left", 16dip)
	Args.Put("top", RowTop)
	Args.Put("width", CardWidth - 32dip)
	#End If
	Args.Put("height", CustomHeight)
	Args.Put("definition", Pref)
	Args.Put("value", Controller.GetValue(Id))
	Dim Target As Object = Entry.Get("target")
	Dim EventName As String = Entry.Get("event")
	Dim Handle As Object = CallSub2(Target, EventName & "_Create", Args)
	CustomHandles.Put(Id, Handle)
	Controls.Put(Id, Handle)
	#If B4J
	RowTop = RowTop + CustomHeight - 34
	#Else If B4A
	RowTop = RowTop + CustomHeight + 8dip
	#End If
End Sub

Private Sub CustomEntry(Pref As Map) As Map
	If Pref.ContainsKey("options") = False Then Return Null
	Dim Options As Map = Pref.Get("options")
	If Options.ContainsKey("renderer") = False Then Return Null
	Dim Name As String = Options.Get("renderer")
	If CustomRenderers.ContainsKey(Name) = False Then Return Null
	Return CustomRenderers.Get(Name)
End Sub

Private Sub DisposeCustomHandles
	For Each Id As String In CustomHandles.Keys
		Dim Pref As Map = Model.GetPreference(Id)
		Dim Entry As Map = CustomEntry(Pref)
		If Entry <> Null Then
			CallSub2(Entry.Get("target"), Entry.Get("event") & "_Dispose", CustomHandles.Get(Id))
		End If
	Next
	CustomHandles.Clear
End Sub

Private Sub ReadCustom(Id As String) As Object
	Dim Pref As Map = Model.GetPreference(Id)
	Dim Entry As Map = CustomEntry(Pref)
	Return CallSub3(Entry.Get("target"), Entry.Get("event") & "_Read", CustomHandles.Get(Id), Pref)
End Sub

Private Sub RefreshCustom(Id As String, Value As Object)
	Dim Pref As Map = Model.GetPreference(Id)
	Dim Entry As Map = CustomEntry(Pref)
	If Entry = Null Then Return
	Dim Args As Map
	Args.Initialize
	Args.Put("definition", Pref)
	Args.Put("value", Value)
	CallSub3(Entry.Get("target"), Entry.Get("event") & "_Refresh", CustomHandles.Get(Id), Args)
End Sub

#If B4J
Private Sub HasAllowClear(Pref As Map) As Boolean
	If Pref.ContainsKey("options") = False Then Return False
	Dim Options As Map = Pref.Get("options")
	If Options.ContainsKey("allowClear") = False Then Return False
	Dim Value As Boolean = Options.Get("allowClear")
	Return Value
End Sub

Private Sub HasCopyToAppStorage(Pref As Map) As Boolean
	If Pref.ContainsKey("options") = False Then Return False
	Dim Options As Map = Pref.Get("options")
	If Options.ContainsKey("copyToAppStorage") = False Then Return False
	Dim Value As Boolean = Options.Get("copyToAppStorage")
	Return Value
End Sub

Private Sub BuildProviderOptions(Pref As Map) As Map
	Dim Source As Map
	Source.Initialize
	If Pref.ContainsKey("options") Then Source = Pref.Get("options")
	Dim Result As Map
	Result.Initialize
	For Each Key As String In Source.Keys
		Result.Put(Key, Source.Get(Key))
	Next
	Result.Put("title", Localization.Text(Pref.Get("titleKey")))
	Return Result
End Sub
#End If

' Reads every control into the draft, validates, and commits on success.
' Returns True when the values were committed.
Public Sub SaveDraft As Boolean
	If BuildError <> "" Then
		SetStatus(BuildError)
		#If B4J
		StatusLabel.Text = BuildError
		#End If
		Return False
	End If
	For Each Id As String In Controls.Keys
		Dim TypeName As String = ControlTypes.Get(Id)
		Dim Value As Object
		#If B4J
		Select TypeName
			Case "file", "directory"
				Dim PathField As TextField = Controls.Get(Id)
				Value = PathField.Text
			Case "text", "password", "number", "time", "datetime"
				Dim Input As TextField = Controls.Get(Id)
				If TypeName = "number" Then
					If IsNumber(Input.Text) = False Then
						StatusLabel.Text = Localization.Text("validation.number") & " (" & Id & ")"
						StatusLabel.TextColor = fx.Colors.From32Bit(Theme.ErrorTextColor)
						Return False
					End If
					Dim NumberValue As Double = Input.Text
					Value = NumberValue
				Else If TypeName = "password" Then
					If PasswordRevealed.GetDefault(Id, False) Then
						Dim PlainInput As TextField = RevealedFields.Get(Id)
						Value = PlainInput.Text
					Else
						Value = Input.Text
					End If
				Else
					Value = Input.Text
				End If
			Case "multiline"
				Dim MultilineInput As TextArea = Controls.Get(Id)
				Value = MultilineInput.Text
			Case "switch", "checkbox"
      Value = ReadBoolControl(Controls.Get(Id))

			Case "multichoice"
				Dim Multi As ListView = Controls.Get(Id)
				Dim SelectedIndices As List = Multi.GetSelectedIndices
				Dim MultiPref As Map = Model.GetPreference(Id)
				Dim MultiOptions As Map = MultiPref.Get("options")
				Dim MultiItems As List = MultiOptions.Get("items")
				Dim SelectedValues As List
				SelectedValues.Initialize
				For Each SelectedIndex As Int In SelectedIndices
					Dim SelectedItem As Map = MultiItems.Get(SelectedIndex)
					SelectedValues.Add(SelectedItem.Get("value"))
				Next
				Value = SelectedValues
			Case "date"
				Dim DateInput As DatePicker = Controls.Get(Id)
				Value = TicksToIso(DateInput.DateTicks)
			Case "slider"
				Dim ValueSlider As Slider = Controls.Get(Id)
				Value = ValueSlider.Value
			Case "choice"
				Dim Choice As ComboBox = Controls.Get(Id)
				Dim Pref As Map = Model.GetPreference(Id)
				Dim PrefOptions As Map = Pref.Get("options")
				Dim Items As List = PrefOptions.Get("items")
				Dim Searchable As Boolean = (ChoiceSearch.IsInitialized And ChoiceSearch.ContainsKey(Id))
				If Searchable Then
					Dim Typed As String = ChoiceText(Choice)
					Dim Found As String = ""
					For Each It As Map In Items
						If Localization.Text(It.Get("titleKey")) = Typed Then Found = It.Get("value")
					Next
					If Found = "" And Typed.Trim <> "" Then
						Dim Matches As Int = 0
						Dim MatchValue As String = ""
						For Each It As Map In Items
							Dim Disp As String = Localization.Text(It.Get("titleKey"))
							If Disp.ToLowerCase.Contains(Typed.ToLowerCase) Then
								Matches = Matches + 1
								MatchValue = It.Get("value")
							End If
						Next
						If Matches = 1 Then Found = MatchValue
					End If
					If Found = "" Then
						StatusLabel.Text = Localization.Text("validation.choice") & " (" & Id & ")"
						StatusLabel.TextColor = fx.Colors.From32Bit(Theme.ErrorTextColor)
						Return False
					End If
					Value = Found
				Else
					If Choice.SelectedIndex < 0 Then
						StatusLabel.Text = Localization.Text("validation.choice") & " (" & Id & ")"
						StatusLabel.TextColor = fx.Colors.From32Bit(Theme.ErrorTextColor)
						Return False
					End If
					Dim SelectedItem As Map = Items.Get(Choice.SelectedIndex)
					Value = SelectedItem.Get("value")
				End If
			Case "custom"
				Value = ReadCustom(Id)
				Dim CustomPref As Map = Model.GetPreference(Id)
				Dim Entry As Map = CustomEntry(CustomPref)
				Dim ValidationError As String = CallSub3(Entry.Get("target"), Entry.Get("event") & "_Validate", Value, CustomPref)
				If ValidationError <> "" Then
					StatusLabel.Text = ValidationError & " (" & Id & ")"
					StatusLabel.TextColor = fx.Colors.From32Bit(Theme.ErrorTextColor)
					Return False
				End If
		End Select
		#Else If B4A
		Select TypeName
			Case "text", "multiline", "password", "number", "date", "time", "datetime"
				Dim Input As EditText = Controls.Get(Id)
				If TypeName = "number" Then
					If IsNumber(Input.Text) = False Then
						SetStatus(Localization.Text("validation.number") & " (" & Id & ")")
						Return False
					End If
					Dim NumberValue As Double = Input.Text
					Value = NumberValue
				Else
					Value = Input.Text
				End If
			Case "switch", "checkbox"
      Value = ReadBoolControl(Controls.Get(Id))

			Case "choice"
				Dim Selector As Spinner = Controls.Get(Id)
				If Selector.SelectedIndex < 0 Then
					SetStatus(Localization.Text("validation.choice") & " (" & Id & ")")
					Return False
				End If
				Dim Pref As Map = Model.GetPreference(Id)
				Dim PrefOptions As Map = Pref.Get("options")
				Dim ChoiceItems As List = PrefOptions.Get("items")
				Dim SelectedItem As Map = ChoiceItems.Get(Selector.SelectedIndex)
				Value = SelectedItem.Get("value")
			Case "multichoice"
				Dim Checks As List = Controls.Get(Id)
				Dim ItemValues As List = MultiValues.Get(Id)
				Dim Selected As List
				Selected.Initialize
				For I = 0 To Checks.Size - 1
					Dim Box As CheckBox = Checks.Get(I)
					If Box.Checked Then Selected.Add(ItemValues.Get(I))
				Next
				Value = Selected
			Case "slider"
				Dim Bar As SeekBar = Controls.Get(Id)
				Dim Minimum As Double = SliderMin.Get(Id)
				Dim Maximum As Double = SliderMax.Get(Id)
				Value = Minimum + (Maximum - Minimum) * (Bar.Value / 1000)
			Case "file", "directory"
				Dim PathField As EditText = Controls.Get(Id)
				Value = PathField.Text
			Case "custom"
				Value = ReadCustom(Id)
				Dim CustomPref As Map = Model.GetPreference(Id)
				Dim Entry As Map = CustomEntry(CustomPref)
				Dim ValidationError As String = CallSub3(Entry.Get("target"), Entry.Get("event") & "_Validate", Value, CustomPref)
				If ValidationError <> "" Then
					SetStatus(ValidationError & " (" & Id & ")")
					Return False
				End If
		End Select
		#End If
		If Controller.SetDraftValue(Id, Value) = False Then
			SetStatus(Controller.LastError)
			#If B4J
			StatusLabel.Text = Controller.LastError
			#End If
			Return False
		End If
	Next
	Dim Validation As String = Controller.ValidateDraft
	If Validation <> "" Then
		SetStatus(Validation)
		#If B4J
		StatusLabel.Text = Validation
		#End If
		Return False
	End If
	Dim DraftValues As Map = Controller.GetDraftValues
	If CallSub2(Callback, EventPrefix & "_BeforeSave", DraftValues) = False Then Return False
	Controller.CommitDraft
	Saved = True
	CallSub2(Callback, EventPrefix & "_AfterSave", Controller.GetValues)
	Return True
End Sub

Private Sub ResetDraft
	Controller.ResetDraftToDefaults
	For Each Id As String In Controls.Keys
		SetControlValue(Id, ControlTypes.Get(Id), Controller.GetDraftValues.Get(Id))
	Next
	SetStatus(Localization.Text("ui.reset_done"))
End Sub

Private Sub SetControlValue (Id As String, TypeName As String, Value As Object)
	#If B4J
	Select TypeName
		Case "text", "password", "number", "time", "datetime", "file", "directory"
			Dim Input As TextField = Controls.Get(Id)
			Input.Text = "" & Value
			If RevealedFields.IsInitialized And RevealedFields.ContainsKey(Id) Then
				Dim PlainInput As TextField = RevealedFields.Get(Id)
				PlainInput.Text = "" & Value
			End If
		Case "multiline"
			Dim MultilineInput As TextArea = Controls.Get(Id)
			MultilineInput.Text = "" & Value
		Case "switch", "checkbox"
      SetBoolControl(Controls.Get(Id), Value)

		Case "date"
			Dim DateInput As DatePicker = Controls.Get(Id)
			DateInput.DateTicks = IsoToTicks(Value)
		Case "slider"
			Dim ValueSlider As Slider = Controls.Get(Id)
			ValueSlider.Value = Value
			Dim SliderValueLabel As Label = SliderLabels.Get(Id)
			SliderValueLabel.Text = "" & ValueSlider.Value
		Case "choice"
			Dim Choice As ComboBox = Controls.Get(Id)
			Dim Pref As Map = Model.GetPreference(Id)
			Dim Options As Map = Pref.Get("options")
			Dim Items As List = Options.Get("items")
			If ChoiceSearch.IsInitialized And ChoiceSearch.ContainsKey(Id) Then
				UpdatingChoice = True
				Choice.Items.Clear
				For Each It As Map In Items
					Choice.Items.Add(Localization.Text(It.Get("titleKey")))
				Next
				UpdatingChoice = False
			End If
			Dim SelectedValue As String = Value
			Choice.SelectedIndex = -1
			For I = 0 To Items.Size - 1
				Dim Item As Map = Items.Get(I)
				Dim ItemValue As String = Item.Get("value")
				If ItemValue = SelectedValue Then Choice.SelectedIndex = I
			Next
		Case "multichoice"
			Dim Multi As ListView = Controls.Get(Id)
			Dim SelectedValues As List = Value
			Dim Pref As Map = Model.GetPreference(Id)
			Dim Options As Map = Pref.Get("options")
			Dim Items As List = Options.Get("items")
			Dim SelectedIndices As List
			SelectedIndices.Initialize
			For I = 0 To Items.Size - 1
				Dim Item As Map = Items.Get(I)
				Dim ItemValue As String = Item.Get("value")
				For Each SelectedObject As Object In SelectedValues
					Dim SelectedValue As String = SelectedObject
					If ItemValue = SelectedValue Then SelectedIndices.Add(I)
				Next
			Next
			Multi.SetSelectedIndices(SelectedIndices)
		Case "custom"
			RefreshCustom(Id, Value)
	End Select
	#Else If B4A
	Select TypeName
		Case "text", "multiline", "password", "number", "date", "time", "datetime", "file", "directory"
			Dim Input As EditText = Controls.Get(Id)
			Input.Text = "" & Value
		Case "switch", "checkbox"
			SetBoolControl(Controls.Get(Id), Value)
		Case "choice"
			Dim Selector As Spinner = Controls.Get(Id)
			Dim Pref As Map = Model.GetPreference(Id)
			Dim Options As Map = Pref.Get("options")
			Dim Items As List = Options.Get("items")
			Dim SelectedValue As String = Value
			Selector.SelectedIndex = -1
			For I = 0 To Items.Size - 1
				Dim Item As Map = Items.Get(I)
				Dim ItemValue As String = Item.Get("value")
				If ItemValue = SelectedValue Then Selector.SelectedIndex = I
			Next
		Case "multichoice"
			Dim Checks As List = Controls.Get(Id)
			Dim ItemValues As List = MultiValues.Get(Id)
			Dim SelectedValues As List = Value
			For I = 0 To Checks.Size - 1
				Dim Box As CheckBox = Checks.Get(I)
				Box.Checked = False
				For Each SelectedObject As Object In SelectedValues
					Dim SelectedValue As String = SelectedObject
					If SelectedValue = ItemValues.Get(I) Then Box.Checked = True
				Next
			Next
		Case "slider"
			Dim Bar As SeekBar = Controls.Get(Id)
			Dim Minimum As Double = SliderMin.Get(Id)
			Dim Maximum As Double = SliderMax.Get(Id)
			Bar.Value = SliderToPosition(Value, Minimum, Maximum)
			Dim ValueLabel As Label = SliderLabels.Get(Id)
			ValueLabel.Text = "" & Value
		Case "custom"
			RefreshCustom(Id, Value)
	End Select
	#End If
End Sub

Private Sub SetStatus (Message As String)
	StatusLabel.Text = Message
	#If B4J
	StatusLabel.TextColor = fx.Colors.From32Bit(Theme.ErrorTextColor)
	#Else If B4A
	StatusLabel.TextColor = Colors.Red
	#End If
End Sub

Private Sub ReadBoolControl (Ctl As Object) As Boolean
	If Ctl Is Button Then
		Dim B As Button = Ctl
		Dim Tag As Object = B.Tag
		If Tag <> Null Then
			Dim TagText As String = Tag
			If TagText.StartsWith("switch|") Then Return SwitchStates.GetDefault(TagText.SubString(7), False)
		End If
	End If
	If Ctl Is CheckBox Then Return Ctl.As(CheckBox).Checked
	Return False
End Sub

' Classic switch renderer, shared by B4J and B4A: a rounded track, a white knob
' and a transparent button overlay that handles clicks and reads the state.
Private Sub SetSwitchValue (Id As String, Value As Boolean)
	If SwitchStates.IsInitialized = False Then Return
	SwitchStates.Put(Id, Value)
	If SwitchTracks.IsInitialized = False Then Return
	If SwitchTracks.ContainsKey(Id) = False Then Return
	Dim Tr As B4XView = SwitchTracks.Get(Id)
	Dim Kn As B4XView = SwitchKnobs.Get(Id)
	If Value Then
		Tr.SetColorAndBorder(Theme.AccentColor, 0, xui.Color_Transparent, 11dip)
		Kn.SetLayoutAnimated(0, 30dip, 8dip, 16dip, 16dip)
	Else
		Tr.SetColorAndBorder(Theme.SwitchTrackColor, 0, xui.Color_Transparent, 11dip)
		Kn.SetLayoutAnimated(0, 10dip, 8dip, 16dip, 16dip)
	End If
	Kn.SetColorAndBorder(xui.Color_White, 0, xui.Color_Transparent, 8dip)
End Sub

Private Sub SetBoolControl (Ctl As Object, Value As Boolean)
	If Ctl Is Button Then
		Dim B As Button = Ctl
		Dim Tag As Object = B.Tag
		If Tag <> Null Then
			Dim TagText As String = Tag
			If TagText.StartsWith("switch|") Then SetSwitchValue(TagText.SubString(7), Value)
		End If
	Else If Ctl Is CheckBox Then
		Ctl.As(CheckBox).Checked = Value
	End If
End Sub

Private Sub RevealIconGlyph (Revealed As Boolean) As String
	' Material Icons: visibility / visibility_off.
	If Revealed Then Return Chr(0xE8F5)
	Return Chr(0xE8F4)
End Sub

Private Sub RevealIconHint (Revealed As Boolean) As String
	Dim Key As String = "ui.show_password"
	If Revealed Then Key = "ui.hide_password"
	Dim Result As String = Localization.Text(Key)
	If Result = Key Then
		' Older host dictionaries may not have the reveal keys yet.
		If Revealed Then Return "Hide password"
		Return "Show password"
	End If
	Return Result
End Sub

Private Sub RefreshRevealIcons
	For Each Id As String In RevealIcons.Keys
		Dim RevealIcon As Button = RevealIcons.Get(Id)
		Dim Revealed As Boolean = PasswordRevealed.GetDefault(Id, False)
		RevealIcon.Text = RevealIconGlyph(Revealed)
		#If B4J
		RevealIcon.TooltipText = RevealIconHint(Revealed)
		#End If
	Next
End Sub

Private Sub ToggleReveal (Id As String)
	If RevealIcons.ContainsKey(Id) = False Then Return
	Dim Revealed As Boolean = Not(PasswordRevealed.GetDefault(Id, False))
	PasswordRevealed.Put(Id, Revealed)
	RefreshRevealIcons
	#If B4J
	Dim Input As TextField = Controls.Get(Id)
	Dim PlainInput As TextField = RevealedFields.Get(Id)
	If Revealed Then
		PlainInput.Text = Input.Text
		PlainInput.Visible = True
		Input.Visible = False
		PlainInput.RequestFocus
	Else
		Input.Text = PlainInput.Text
		PlainInput.Visible = False
		Input.Visible = True
		Input.RequestFocus
	End If
	#Else If B4A
	Dim Input As EditText = Controls.Get(Id)
	Input.PasswordMode = Not(Revealed)
	#End If
End Sub

Private Sub prefsReveal_Click
	Dim RevealIcon As Button = Sender
	ToggleReveal("" & RevealIcon.Tag)
End Sub

#If B4J
Private Sub dlg_Click
	Dim Source As Object = Sender
	If Source Is Button Then
		Dim B As Button = Source
		If B.Tag <> Null Then
			Dim Tag As String = B.Tag
			If Tag = "headerclose" Then
				DialogForm.Close
				Return
			End If
			If Tag.StartsWith("switch|") Then
				Dim SwId As String = Tag.SubString(7)
				SetSwitchValue(SwId, Not(SwitchStates.GetDefault(SwId, False)))
				Return
			End If
			If Tag.StartsWith("browse|") Then
				BrowseFile(Tag.SubString(7))
				Return
			Else If Tag.StartsWith("clear|") Then
				ClearFile(Tag.SubString(6))
				Return
			End If
		End If
		If B.Text = Localization.Text("ui.save") Then
			If SaveDraft Then DialogForm.Close
		End If
		If B.Text = Localization.Text("ui.cancel") Then DialogForm.Close
		If B.Text = Localization.Text("ui.reset") Then ResetDraft
		If B.Text = Localization.Text("ui.language") Then Language_Click
		If B.Text = Localization.Text("ui.theme") Then Theme_Click
	End If
End Sub

Private Sub BrowseFile(Id As String)
	Dim Pref As Map = Model.GetPreference(Id)
	Dim TypeName As String = Pref.Get("type")
	Dim Options As Map = BuildProviderOptions(Pref)
	Dim Result As PrefsFileResult
	If TypeName = "directory" Then
		Result = FileProvider.SelectDirectory(Options)
	Else
		Result = FileProvider.SelectFile(Options)
	End If
	If Result.Success Then
		Dim Stored As String = Result.Locator
		If TypeName = "file" And HasCopyToAppStorage(Pref) Then
			Dim Copied As String = FileProvider.CopyToAppStorage(Result.Path, "")
			If Copied <> "" Then Stored = Copied
		End If
		Dim Field As TextField = Controls.Get(Id)
		Field.Text = Stored
		StatusLabel.Text = ""
	Else If Result.Cancelled Then
		' Keep the existing value.
	Else
		StatusLabel.Text = Result.Message
		StatusLabel.TextColor = fx.Colors.From32Bit(Theme.ErrorTextColor)
	End If
End Sub

Private Sub ClearFile(Id As String)
	Dim Field As TextField = Controls.Get(Id)
	Field.Text = ""
End Sub

Private Sub Language_Click
	Localization.ToggleLanguage
	DialogForm.Title = Localization.Text(Model.GetTitleKey)
	If HeaderTitle.IsInitialized Then HeaderTitle.Text = Localization.Text(Model.GetTitleKey)
	RefreshLocalization
End Sub

Private Sub RefreshLocalization
	Dim Sections As List = Model.GetSections
	For Each Section As Map In Sections
		Dim SectionControl As Label = SectionLabels.Get(Section.Get("id"))
		SectionControl.Text = Localization.Text(Section.Get("titleKey"))
		Dim Preferences As List = Section.Get("preferences")
		For Each Pref As Map In Preferences
			Dim Id As String = Pref.Get("id")
			If Pref.Get("type") = "switch" Then
				Dim Lbl As Label = TitleLabels.Get(Id)
				Lbl.Text = Localization.Text(Pref.Get("titleKey"))
			Else If Pref.Get("type") = "checkbox" Then
				Dim Check As CheckBox = Controls.Get(Id)
				Check.Text = Localization.Text(Pref.Get("titleKey"))
			Else If Pref.Get("type") = "label" Then
				Dim InfoLabel As Label = TitleLabels.Get(Id)
				Dim InfoKey As String = Pref.Get("titleKey")
				If Pref.ContainsKey("descriptionKey") Then InfoKey = Pref.Get("descriptionKey")
				InfoLabel.Text = Localization.Text(InfoKey)
			Else If Pref.Get("type") = "action" Then
				Dim ActionButton As Button = ActionButtons.Get(Id)
				ActionButton.Text = Localization.Text(Pref.Get("titleKey"))
			Else
				Dim Title As Label = TitleLabels.Get(Id)
				Title.Text = Localization.Text(Pref.Get("titleKey"))
			End If
			If Pref.Get("type") = "custom" Then
				RefreshCustom(Id, ReadCustom(Id))
			Else If Pref.Get("type") = "choice" Then
				Dim Choice As ComboBox = Controls.Get(Id)
				Dim SelectedIndex As Int = Choice.SelectedIndex
				UpdatingChoice = True
				Choice.Items.Clear
				Dim PrefOptions As Map = Pref.Get("options")
				Dim ChoiceItems As List = PrefOptions.Get("items")
				For Each Item As Map In ChoiceItems
					Choice.Items.Add(Localization.Text(Item.Get("titleKey")))
				Next
				Choice.SelectedIndex = SelectedIndex
				UpdatingChoice = False
			Else If Pref.Get("type") = "multichoice" Then
				Dim Multi As ListView = Controls.Get(Id)
				Dim SelectedIndices As List = Multi.GetSelectedIndices
				Multi.Items.Clear
				Dim PrefOptions As Map = Pref.Get("options")
				Dim MultiItems As List = PrefOptions.Get("items")
				For Each Item As Map In MultiItems
					Multi.Items.Add(Localization.Text(Item.Get("titleKey")))
				Next
				Multi.SetSelectedIndices(SelectedIndices)
			End If
		Next
	Next
	RefreshFileButtons
	RefreshRevealIcons
	RefreshButtons
End Sub

Private Sub RefreshFileButtons
	For Each ButtonId As String In BrowseButtons.Keys
		Dim BrowseButton As Button = BrowseButtons.Get(ButtonId)
		BrowseButton.Text = Localization.Text("ui.browse")
		BrowseButton.Style = SecondaryButtonCss
	Next
	For Each ButtonId As String In ClearButtons.Keys
		Dim ClearButton As Button = ClearButtons.Get(ButtonId)
		ClearButton.Text = Localization.Text("ui.clear")
		ClearButton.Style = SecondaryButtonCss
	Next
End Sub

Private Sub Theme_Click
	' A host can handle <prefix>_ThemeToggle to swap in its own light/dark theme
	' (for example, one built from the app's palette) instead of the library defaults.
	If SubExists(Callback, EventPrefix & "_ThemeToggle") Then
		CallSub(Callback, EventPrefix & "_ThemeToggle")
		Return
	End If
	Theme.Toggle
	RefreshTheme
End Sub

' Applies a theme to an already-open dialog. The facade calls this when the
' host handles <prefix>_ThemeToggle and builds the replacement theme.
Public Sub SetTheme (Value As PrefsTheme)
	Theme = Value
	If Showing = False Then Return
	RefreshTheme
End Sub

Private Sub RefreshTheme
	ApplyTheme
	If HeaderPanel.IsInitialized Then
		ApplyHeaderStyle
		HeaderTitle.TextColor = fx.Colors.From32Bit(Theme.HeaderTextColor)
		HeaderTitle.Font = fx.CreateFont("System", 15, True, False)
		HeaderClose.Text = Theme.HeaderCloseText
		HeaderClose.Style = HeaderCloseCss
	End If
	ApplyUiFonts
	For Each Id As String In TitleLabels.Keys
		Dim Node As Object = TitleLabels.Get(Id)
		If Node Is Label Then
			Dim Title As Label = Node
			Title.TextColor = fx.Colors.From32Bit(Theme.TextColor)
		Else If Node Is CheckBox Then
			Dim Check As CheckBox = Node
			Check.TextColor = fx.Colors.From32Bit(Theme.TextColor)
			Check.Style = "-fx-accent: " & ColorCss(Theme.AccentColor) & "; -fx-focus-color: " & CheckboxFocusColorCss & "; -fx-faint-focus-color: " & CheckboxFaintFocusCss & ";"
		End If
	Next
	For Each Id As String In SwitchStates.Keys
		SetSwitchValue(Id, SwitchStates.Get(Id))
	Next
	For Each Id As String In SectionLabels.Keys
		Dim SectionTitle As Label = SectionLabels.Get(Id)
		SectionTitle.TextColor = fx.Colors.From32Bit(Theme.SecondaryTextColor)
	Next
	For Each Id As String In Controls.Keys
		Dim TypeName As String = ControlTypes.Get(Id)
		If TypeName = "password" Then
			Dim Input As TextField = Controls.Get(Id)
			Input.Style = PasswordInputCss
		Else If TypeName = "text" Or TypeName = "number" Or TypeName = "time" Or TypeName = "datetime" Then
			Dim Input As TextField = Controls.Get(Id)
			Input.Style = InputCss
		Else If TypeName = "file" Or TypeName = "directory" Then
			Dim PathField As TextField = Controls.Get(Id)
			PathField.Style = InputCss
		Else If TypeName = "multiline" Then
			Dim MultilineInput As TextArea = Controls.Get(Id)
			MultilineInput.Style = InputCss
		Else If TypeName = "choice" Then
			Dim Choice As ComboBox = Controls.Get(Id)
			Choice.Style = InputCss
		Else If TypeName = "multichoice" Then
			Dim Multi As ListView = Controls.Get(Id)
			Multi.Style = InputCss
		Else If TypeName = "date" Then
			Dim DateInput As DatePicker = Controls.Get(Id)
			DateInput.Style = DateInputCss
		Else If TypeName = "slider" Then
			Dim ValueSlider As Slider = Controls.Get(Id)
			ValueSlider.Style = SliderCss
			Dim SliderValueLabel As Label = SliderLabels.Get(Id)
			SliderValueLabel.TextColor = fx.Colors.From32Bit(Theme.TextColor)
		Else If TypeName = "custom" Then
			RefreshCustom(Id, ReadCustom(Id))
		End If
	Next
	For Each Id As String In RevealedFields.Keys
		Dim PlainInput As TextField = RevealedFields.Get(Id)
		PlainInput.Style = PasswordInputCss
	Next
	For Each Id As String In RevealIcons.Keys
		Dim RevealIcon As Button = RevealIcons.Get(Id)
		RevealIcon.TextColor = fx.Colors.From32Bit(Theme.SecondaryTextColor)
	Next
	For Each Id As String In ActionButtons.Keys
		Dim ActionButton As Button = ActionButtons.Get(Id)
		ActionButton.Style = "-fx-background-color: " & ColorCss(Theme.AccentColor) & "; -fx-text-fill: " & ColorCss(Theme.PrimaryButtonTextColor) & "; -fx-focus-color: " & FocusColorCss & "; -fx-faint-focus-color: " & FaintFocusCss & ";"
	Next
	RefreshFileButtons
	RefreshRevealIcons
	RefreshButtons
	ApplyUiFonts
End Sub

Private Sub prefsAction_Click
	Dim ActionButton As Button = Sender
	Dim PreferenceId As String = ActionButton.Tag
	CallSub2(Callback, EventPrefix & "_Action", PreferenceId)
End Sub

Private Sub dlg_ValueChange(Value As Double)
	Dim ValueSlider As Slider = Sender
	Dim Id As String = ValueSlider.Tag
	If SliderLabels.ContainsKey(Id) = False Then Return
	Dim SliderValueLabel As Label = SliderLabels.Get(Id)
	SliderValueLabel.Text = "" & Value
End Sub

Private Sub AttachFocus (V As B4XView)
	ApplyFocusability(V)
	#If B4J
	Try
		Dim jo As JavaObject = V
		Dim Listener As Object = jo.CreateEvent("javafx.beans.value.ChangeListener", "PrefsFocus", Null)
		Dim Prop As JavaObject = jo.RunMethod("focusedProperty", Null)
		Prop.RunMethod("addListener", Array(Listener))
	Catch
		Log("AttachFocus: " & LastException.Message)
	End Try
	#End If
End Sub

Private Sub FocusSuffix As String
	If Theme.FocusRingVisible = False Then Return ""
	Return " -fx-border-color: " & ColorCss(Theme.AccentColor) & "; -fx-border-width: 2; -fx-border-radius: 4;"
End Sub

Private Sub FocusSuffixCheck As String
	If Theme.FocusRingVisible = False Then Return ""
	' CheckBox/switch rows need breathing room: draw the ring slightly outside the
	' control bounds instead of hugging the box and label.
	Return " -fx-border-color: " & ColorCss(Theme.AccentColor) & "; -fx-border-width: 2; -fx-border-radius: 6; -fx-border-insets: -4 -4 -4 -12;"
End Sub

Private Sub FocusSuffixHeaderClose As String
	If Theme.FocusRingVisible = False Or Theme.HeaderCloseFocusRingVisible = False Then Return ""
	' The header uses the accent color as its background, so an accent-colored
	' ring disappears. Use the header text color (which is chosen to contrast
	' with the accent) for the close button ring.
	Return " -fx-border-color: " & ColorCss(Theme.PrimaryButtonTextColor) & "; -fx-border-width: 2; -fx-border-radius: 4;"
End Sub

Private Sub StripFocusSuffix (Base As String) As String
	If FocusSuffix <> "" Then Base = Base.Replace(FocusSuffix, "")
	If FocusSuffixCheck <> "" Then Base = Base.Replace(FocusSuffixCheck, "")
	If FocusSuffixHeaderClose <> "" Then Base = Base.Replace(FocusSuffixHeaderClose, "")
	Return Base
End Sub

Private Sub IsSwitchOverlay (V As B4XView) As Boolean
	Dim TagValue As Object = V.Tag
	If TagValue = Null Then Return False
	Return ("" & TagValue).StartsWith("switch|")
End Sub

Private Sub IsHeaderClose (V As B4XView) As Boolean
	Dim TagValue As Object = V.Tag
	If TagValue = Null Then Return False
	Return ("" & TagValue) = "headerclose"
End Sub

Private Sub PrefsFocus_Event (MethodName As String, Args() As Object) As Object
	#If B4J
	Try
		Dim V As B4XView
		Try
			Dim Obs As JavaObject = Args(0)
			V = Obs.RunMethod("getBean", Null)
		Catch
			V = Sender
		End Try
		If V.IsInitialized = False Then Return Null
		Dim Focused As Boolean = Args(2)
		Dim Suffix As String = FocusSuffix
		If V Is CheckBox Then
			If Theme.CheckboxFocusRingVisible = False Then
				Suffix = ""
			Else
				Suffix = FocusSuffixCheck
			End If
		Else If IsSwitchOverlay(V) Then
			If Theme.SwitchFocusRingVisible = False Then Suffix = ""
		Else If IsHeaderClose(V) Then
			If Theme.HeaderCloseFocusRingVisible = False Then
				Suffix = ""
			Else
				Suffix = FocusSuffixHeaderClose
			End If
		End If
		Dim Node As JavaObject = V
		Dim Base As String = Node.RunMethod("getStyle", Null)
		If Base = Null Then Base = ""
		Base = StripFocusSuffix(Base)
		If Focused And Theme.FocusEnabled And Suffix <> "" Then
			Node.RunMethod("setStyle", Array(Base & Suffix))
		Else
			Node.RunMethod("setStyle", Array(Base))
		End If
	Catch
		Log("PrefsFocus: " & LastException.Message)
	End Try
	#End If
	Return Null
End Sub

Private Sub ApplyFocusability (V As B4XView)
	#If B4J
	Try
		Dim Jo As JavaObject = V
		Jo.RunMethod("setFocusTraversable", Array(Theme.FocusEnabled))
	Catch
		Log("ApplyFocusability: " & LastException.Message)
	End Try
	#End If
End Sub

Private Sub CheckboxFocusColorCss As String
	If Theme.FocusRingVisible And Theme.CheckboxFocusRingVisible Then Return ColorCss(Theme.AccentColor)
	Return "transparent"
End Sub

Private Sub CheckboxFaintFocusCss As String
	If Theme.FocusRingVisible And Theme.CheckboxFocusRingVisible Then Return FaintCss(Theme.AccentColor)
	Return "transparent"
End Sub

Private Sub FocusColorCss As String
	If Theme.FocusRingVisible Then Return ColorCss(Theme.AccentColor)
	Return "transparent"
End Sub

Private Sub FaintFocusCss As String
	If Theme.FocusRingVisible Then Return FaintCss(Theme.AccentColor)
	Return "transparent"
End Sub

Private Sub SliderCss As String
	Return "-fx-accent: " & ColorCss(Theme.AccentColor) & "; -fx-focus-color: " & FocusColorCss & "; -fx-faint-focus-color: " & FaintFocusCss & ";"
End Sub

Private Sub ApplyHeaderStyle
	If HeaderPanel.IsInitialized = False Then Return
	Dim R As Int = Theme.DialogCornerRadius
	Dim Css As String = "-fx-background-color: " & ColorCss(Theme.HeaderBackgroundColor) & "; -fx-background-radius: " & R & " " & R & " 0 0;"
	If Theme.DialogBorderWidth > 0 Then
		Dim Bc As String = ColorCss(Theme.DialogBorderColor)
		Css = Css & " -fx-border-color: " & Bc & " " & Bc & " transparent " & Bc & "; -fx-border-width: " & Theme.DialogBorderWidth & " " & Theme.DialogBorderWidth & " 0 " & Theme.DialogBorderWidth & "; -fx-border-radius: " & R & " " & R & " 0 0;"
	End If
	Dim Jo As JavaObject = HeaderPanel
	Jo.RunMethod("setStyle", Array(Css))
End Sub

Private Sub HeaderCloseCss As String
	Dim Css As String = "-fx-background-color: transparent; -fx-background-insets: 0; -fx-text-fill: " & ColorCss(Theme.HeaderTextColor) & "; -fx-padding: 0; -fx-alignment: center; -fx-font-size: " & Theme.HeaderCloseFontSize & "; -fx-font-weight: bold;"
	If Theme.HeaderCloseFontFamily <> "" Then Css = Css & " -fx-font-family: " & Chr(34) & Theme.HeaderCloseFontFamily & Chr(34) & ";"
	If Theme.FocusRingVisible And Theme.HeaderCloseFocusRingVisible Then
		Css = Css & " -fx-focus-color: " & ColorCss(Theme.HeaderTextColor) & "; -fx-faint-focus-color: " & FaintCss(Theme.HeaderTextColor) & ";"
	Else
		Css = Css & " -fx-focus-color: transparent; -fx-faint-focus-color: transparent;"
	End If
	Return Css
End Sub

Private Sub ChoiceText (C As ComboBox) As String
	Dim Jo As JavaObject = C
	Dim Editor As JavaObject = Jo.RunMethod("getEditor", Null)
	If Editor.IsInitialized = False Then Return ""
	Return Editor.RunMethod("getText", Null)
End Sub

Private Sub ApplyChoiceFilter (Id As String, New As String, Ed As JavaObject)
	If UpdatingChoice Then Return
	If ChoiceSearch.IsInitialized = False Then Return
	If ChoiceSearch.ContainsKey(Id) = False Then Return
	Dim C As ComboBox = Controls.Get(Id)
	If ChoiceLastFilter.IsInitialized Then
		If ChoiceLastFilter.GetDefault(Id, "") = New Then Return
	End If
	ChoiceLastFilter.Put(Id, New)
	Dim Pref As Map = Model.GetPreference(Id)
	Dim PrefOptions As Map = Pref.Get("options")
	Dim All As List = PrefOptions.Get("items")
	Dim Exact As Boolean = False
	For Each It As Map In All
		If Localization.Text(It.Get("titleKey")) = New Then Exact = True
	Next
	Dim Keep As String = Ed.RunMethod("getText", Null)
	Dim Caret As Int = Ed.RunMethod("getCaretPosition", Null)
	Dim Cjo2 As JavaObject = C
	Cjo2.RunMethod("hide", Null)
	UpdatingChoice = True
	C.Items.Clear
	Dim Low As String = New.ToLowerCase
	For Each It As Map In All
		Dim T As String = Localization.Text(It.Get("titleKey"))
		If Exact Or New = "" Or T.ToLowerCase.Contains(Low) Then C.Items.Add(T)
	Next
	If C.Items.Size > 0 Then C.SelectedIndex = 0
	UpdatingChoice = False
	If Ed.RunMethod("getText", Null) <> Keep Then
		Ed.RunMethod("setText", Array(Keep))
		Ed.RunMethod("positionCaret", Array(Caret))
	End If
	If New <> "" Then
		Dim Cjo As JavaObject = C
		Cjo.RunMethod("show", Null)
	End If
End Sub

Private Sub dlg_TextChanged (Old As String, New As String)
	Dim Ed As JavaObject = Sender
	Dim Tag As Object = Ed.RunMethod("getUserData", Null)
	If Tag = Null Then Return
	ApplyChoiceFilter(Tag, New, Ed)
End Sub

Private Sub ChoiceKey_Event (MethodName As String, Args() As Object) As Object
	Dim Ed As JavaObject = Sender
	Dim Tag As Object = Ed.RunMethod("getUserData", Null)
	If Tag = Null Then Return Null
	Dim Ev As JavaObject = Args(0)
	Dim Code As String = "" & Ev.RunMethod("getCode", Null)
	Select Code
		Case "UP", "DOWN", "LEFT", "RIGHT", "ENTER", "TAB", "ESCAPE", "HOME", "END", "PAGE_UP", "PAGE_DOWN"
			Return Null
	End Select
	ApplyChoiceFilter(Tag, Ed.RunMethod("getText", Null), Ed)
	Return Null
End Sub

Private Sub FormX As Double
	Dim RP As JavaObject = DialogForm.RootPane
	Dim SceneObj As JavaObject = RP.RunMethod("getScene", Null)
	Dim Stage As JavaObject = SceneObj.RunMethod("getWindow", Null)
	Return Stage.RunMethod("getX", Null)
End Sub

Private Sub FormY As Double
	Dim RP As JavaObject = DialogForm.RootPane
	Dim SceneObj As JavaObject = RP.RunMethod("getScene", Null)
	Dim Stage As JavaObject = SceneObj.RunMethod("getWindow", Null)
	Return Stage.RunMethod("getY", Null)
End Sub

Private Sub SetFormPos (X As Double, Y As Double)
	Dim RP As JavaObject = DialogForm.RootPane
	Dim SceneObj As JavaObject = RP.RunMethod("getScene", Null)
	Dim Stage As JavaObject = SceneObj.RunMethod("getWindow", Null)
	Stage.RunMethod("setX", Array(X))
	Stage.RunMethod("setY", Array(Y))
End Sub

Private Sub HeaderPressed_Event (MethodName As String, Args() As Object)
	Dim Ev As JavaObject = Args(0)
	If Ev.RunMethod("getY", Null) > HeaderHeight Then Return
	Dragging = True
	DragStartX = Ev.RunMethod("getScreenX", Null)
	DragStartY = Ev.RunMethod("getScreenY", Null)
	DragLeft = FormX
	DragTop = FormY
End Sub

Private Sub HeaderDragged_Event (MethodName As String, Args() As Object)
	If Dragging = False Then Return
	Dim Ev As JavaObject = Args(0)
	SetFormPos(DragLeft + (Ev.RunMethod("getScreenX", Null) - DragStartX), DragTop + (Ev.RunMethod("getScreenY", Null) - DragStartY))
End Sub

Private Sub HeaderHoverIn_Event (MethodName As String, Args() As Object)
	HeaderClose.Style = HeaderCloseCss & " -fx-background-color: #e53935; -fx-text-fill: white;"
End Sub

Private Sub HeaderHoverOut_Event (MethodName As String, Args() As Object)
	HeaderClose.Style = HeaderCloseCss
End Sub

Private Sub HeaderReleased_Event (MethodName As String, Args() As Object)
	Dragging = False
End Sub

Private Sub AttachEscHandler
	#If B4J
	Try
		Dim Root As JavaObject = DialogForm.RootPane
		Dim Handler As Object = Root.CreateEvent("javafx.event.EventHandler", "DialogEsc", Null)
		Dim KeyEvent As JavaObject
		KeyEvent.InitializeStatic("javafx.scene.input.KeyEvent")
		Root.RunMethod("addEventFilter", Array(KeyEvent.GetField("KEY_PRESSED"), Handler))
	Catch
		Log("AttachEscHandler: " & LastException.Message)
	End Try
	#End If
End Sub

Private Sub DialogEsc_Event (MethodName As String, Args() As Object) As Object
	#If B4J
	Try
		Dim Event As JavaObject = Args(0)
		If ("" & Event.RunMethod("getCode", Null)) = "ESCAPE" Then
			If DialogForm.Visible Then DialogForm.Close
		End If
	Catch
		Log("DialogEsc: " & LastException.Message)
	End Try
	#End If
	Return Null
End Sub
Private Sub ApplyTheme
	Dim Radius As Int = Max(0, Theme.DialogCornerRadius)
	Dim Css As String = "-fx-background-color: " & ColorCss(Theme.BackgroundColor) & "; -prefs-input-bg: " & ColorCss(Theme.InputBackgroundColor) & "; -prefs-input-text: " & ColorCss(Theme.TextColor) & "; -prefs-input-border: " & ColorCss(Theme.InputBorderColor) & "; -prefs-accent: " & ColorCss(Theme.AccentColor) & "; -prefs-checkmark-text: " & ColorCss(Theme.PrimaryButtonTextColor) & "; -prefs-header-text: " & ColorCss(Theme.HeaderTextColor) & ";"
	If Radius > 0 Then Css = Css & " -fx-background-radius: " & Radius & "; -fx-border-radius: " & Radius & ";"
	If Theme.DialogBorderVisible And Theme.DialogBorderWidth > 0 Then Css = Css & " -fx-border-color: " & ColorCss(Theme.DialogBorderColor) & "; -fx-border-width: " & Theme.DialogBorderWidth & ";"
	If Radius > 0 Then
		DialogForm.BackColor = fx.Colors.From32Bit(0)
	Else
		DialogForm.BackColor = fx.Colors.From32Bit(Theme.BackgroundColor)
	End If
	DialogForm.RootPane.Style = Css
	ApplyDialogClip
End Sub

Private Sub ApplyDialogClip
	Try
		Dim Root As JavaObject = DialogForm.RootPane
		Dim Radius As Int = Max(0, Theme.DialogCornerRadius)
		If Radius = 0 Then
			Dim NoClip As Object = Null
			Root.RunMethod("setClip", Array(NoClip))
			Return
		End If
		Dim W As Double = ContentWidth + 40
		Dim H As Double = DialogHeight
		Dim Arc As Double = Radius * 2
		Dim Clipper As JavaObject
		Clipper.InitializeNewInstance("javafx.scene.shape.Rectangle", Array(0.0, 0.0, W, H))
		Clipper.RunMethod("setArcWidth", Array(Arc))
		Clipper.RunMethod("setArcHeight", Array(Arc))
		Root.RunMethod("setClip", Array(Clipper))
	Catch
		Log("ApplyDialogClip: " & LastException.Message)
	End Try
End Sub

Private Sub RefreshButtons
	SaveButton.Text = Localization.Text("ui.save")
	CancelButton.Text = Localization.Text("ui.cancel")
	ResetButton.Text = Localization.Text("ui.reset")
	LanguageButton.Text = Localization.Text("ui.language")
	ThemeButton.Text = Localization.Text("ui.theme")
	SaveButton.TextColor = fx.Colors.From32Bit(Theme.PrimaryButtonTextColor)
	SaveButton.Style = "-fx-background-color: " & ColorCss(Theme.AccentColor) & "; -fx-text-fill: " & ColorCss(Theme.PrimaryButtonTextColor) & "; -fx-font-weight: bold; -fx-background-radius: 4; -fx-focus-color: " & FocusColorCss & "; -fx-faint-focus-color: " & FaintFocusCss & ";"
	CancelButton.TextColor = fx.Colors.From32Bit(Theme.SecondaryButtonTextColor)
	CancelButton.Style = SecondaryButtonCss
	ResetButton.TextColor = fx.Colors.From32Bit(Theme.SecondaryButtonTextColor)
	ResetButton.Style = SecondaryButtonCss
	LanguageButton.TextColor = fx.Colors.From32Bit(Theme.SecondaryButtonTextColor)
	LanguageButton.Style = SecondaryButtonCss
	ThemeButton.TextColor = fx.Colors.From32Bit(Theme.SecondaryButtonTextColor)
	ThemeButton.Style = SecondaryButtonCss
End Sub

Private Sub UiFontFamily As String
	If Theme.UiFont = Null Then Return ""
	Dim F As Font = Theme.UiFont
	Return F.FamilyName
End Sub

Private Sub UiFontCss As String
	Dim Family As String = UiFontFamily
	If Family = "" Then Return ""
	Dim Css As String = " -fx-font-family: " & Chr(34) & Family & Chr(34) & ";"
	If Theme.UiFontSize > 0 Then Css = Css & " -fx-font-size: " & Theme.UiFontSize & ";"
	Return Css
End Sub

Private Sub FontSizeFor (Current As Double) As Double
	If Theme.UiFontSize > 0 Then Return Theme.UiFontSize
	Return Current
End Sub

Private Sub ApplyLabelFont (V As Object, Bold As Boolean)
	If Theme.UiFont = Null Then Return
	Dim Family As String = UiFontFamily
	If Family = "" Then Return
	If V Is Label Then
		Dim L As Label = V
		L.Font = fx.CreateFont(Family, FontSizeFor(L.Font.Size), Bold, False)
	Else If V Is CheckBox Then
		Dim C As CheckBox = V
		C.Font = fx.CreateFont(Family, FontSizeFor(C.Font.Size), Bold, False)
	End If
End Sub

Private Sub ApplyButtonFont (B As Button)
	Dim Bold As Boolean = Theme.ButtonBold
	If Theme.UiFont = Null Then
		If Bold Then
			If B.Style.Contains("-fx-font-weight: bold;") = False Then B.Style = B.Style & " -fx-font-weight: bold;"
		End If
		Return
	End If
	Dim Family As String = UiFontFamily
	If Family = "" Then Return
	B.Font = fx.CreateFont(Family, FontSizeFor(B.Font.Size), Bold, False)
	If Bold Then
		If B.Style.Contains("-fx-font-weight: bold;") = False Then B.Style = B.Style & " -fx-font-weight: bold;"
	End If
End Sub

Private Sub DateInputCss As String
	' DatePicker has a heavier default border; keep it to 1px like the other inputs.
	Return InputCss & " -fx-border-width: 1; -fx-border-color: " & ColorCss(Theme.InputBorderColor) & "; -fx-border-radius: 4; -fx-background-radius: 4; -fx-background-insets: 0;"
End Sub

Private Sub InputCss As String
	Return "-fx-control-inner-background: " & ColorCss(Theme.InputBackgroundColor) & "; -fx-background-color: " & ColorCss(Theme.InputBackgroundColor) & "; -fx-text-fill: " & ColorCss(Theme.TextColor) & "; -fx-prompt-text-fill: " & ColorCss(Theme.SecondaryTextColor) & "; -fx-accent: " & ColorCss(Theme.AccentColor) & "; -fx-focus-color: " & FocusColorCss & "; -fx-faint-focus-color: " & FaintFocusCss & "; -fx-border-color: " & ColorCss(Theme.InputBorderColor) & "; -fx-border-radius: 4; -fx-background-radius: 4;" & UiFontCss
End Sub

' Password fields keep room on the right so the inline reveal icon never covers
' the text or caret.
Private Sub PasswordInputCss As String
	Return InputCss & " -fx-padding: 4 34 4 8;"
End Sub

' The reveal control is a transparent button so it looks like an inline glyph
' while still supporting keyboard activation and click events.
Private Sub RevealIconCss As String
	Return "-fx-background-color: transparent; -fx-padding: 0; -fx-background-radius: 0; -fx-focus-color: transparent; -fx-faint-focus-color: transparent;"
End Sub

Private Sub SecondaryButtonCss As String
	Return "-fx-background-color: " & ColorCss(Theme.SecondaryButtonBackgroundColor) & "; -fx-text-fill: " & ColorCss(Theme.SecondaryButtonTextColor) & "; -fx-background-radius: 4; -fx-focus-color: " & FocusColorCss & "; -fx-faint-focus-color: " & FaintFocusCss & ";"
End Sub

Private Sub ColorCss(Color As Int) As String
	Dim R As Int = Bit.And(Bit.ShiftRight(Color, 16), 255)
	Dim G As Int = Bit.And(Bit.ShiftRight(Color, 8), 255)
	Dim B As Int = Bit.And(Color, 255)
	Return "rgb(" & R & "," & G & "," & B & ")"
End Sub

Private Sub FaintCss(Color As Int) As String
	Dim R As Int = Bit.And(Bit.ShiftRight(Color, 16), 255)
	Dim G As Int = Bit.And(Bit.ShiftRight(Color, 8), 255)
	Dim B As Int = Bit.And(Color, 255)
	Return "rgba(" & R & "," & G & "," & B & ",0.45)"
End Sub

Private Sub IsoToTicks(Value As String) As Long
	If Value = "" Then Return 0
	Dim PreviousFormat As String = DateTime.DateFormat
	DateTime.DateFormat = "yyyy-MM-dd"
	Try
		Dim Result As Long = DateTime.DateParse(Value)
		DateTime.DateFormat = PreviousFormat
		Return Result
	Catch
		DateTime.DateFormat = PreviousFormat
		Return 0
	End Try
End Sub

Private Sub TicksToIso(Ticks As Long) As String
	If Ticks = 0 Then Return ""
	Dim PreviousFormat As String = DateTime.DateFormat
	DateTime.DateFormat = "yyyy-MM-dd"
	Dim Result As String = DateTime.Date(Ticks)
	DateTime.DateFormat = PreviousFormat
	Return Result
End Sub
#End If

#If B4A
Private Sub ApplyViewFont (V As Object, Bold As Boolean)
	If Theme.UiFont = Null Then Return
	Dim F As Typeface = Theme.UiFont
	If Bold Then F = Typeface.CreateNew(F, Typeface.STYLE_BOLD)
	If V Is CheckBox Then
		Dim C As CheckBox = V
		C.Typeface = F
		If Theme.UiFontSize > 0 Then C.TextSize = Theme.UiFontSize
	Else If V Is Label Then
		Dim L As Label = V
		L.Typeface = F
		If Theme.UiFontSize > 0 Then L.TextSize = Theme.UiFontSize
	Else If V Is EditText Then
		Dim E As EditText = V
		E.Typeface = F
		If Theme.UiFontSize > 0 Then E.TextSize = Theme.UiFontSize
	Else If V Is List Then
		Dim Lst As List = V
		For Each Item As Object In Lst
			ApplyViewFont(Item, Bold)
		Next
	End If
End Sub

Private Sub ApplyButtonFont (B As Button)
	Dim Bold As Boolean = Theme.ButtonBold
	If Theme.UiFont = Null Then
		If Bold Then B.Typeface = Typeface.DEFAULT_BOLD
		Return
	End If
	Dim F As Typeface = Theme.UiFont
	If Bold Then F = Typeface.CreateNew(F, Typeface.STYLE_BOLD)
	B.Typeface = F
	If Theme.UiFontSize > 0 Then B.TextSize = Theme.UiFontSize
End Sub

Private Sub PadPasswordInput (Field As EditText)
	Try
		Dim Jo As JavaObject = Field
		Dim LeftPad As Int = Jo.RunMethod("getPaddingLeft", Null)
		Dim TopPad As Int = Jo.RunMethod("getPaddingTop", Null)
		Dim RightPad As Int = Jo.RunMethod("getPaddingRight", Null)
		Dim BottomPad As Int = Jo.RunMethod("getPaddingBottom", Null)
		Jo.RunMethod("setPadding", Array(LeftPad, TopPad, RightPad + 48dip, BottomPad))
	Catch
		Log("PadPasswordInput: " & LastException.Message)
	End Try
End Sub

Private Sub dlg_Click
	Dim Source As Object = Sender
	If Source Is Button Then
		Dim B As Button = Source
		Dim Action As String = "" & B.Tag
		If Action.StartsWith("switch|") Then
			Dim SwId As String = Action.SubString(7)
			SetSwitchValue(SwId, Not(SwitchStates.GetDefault(SwId, False)))
		Else If Action = "save" Then
			If SaveDraft Then CloseOverlay
		Else If Action = "cancel" Then
			Controller.CancelDraft
			CloseOverlay
		Else If Action = "reset" Then
			ResetDraft
		Else If Action = "language" Then
			Language_Click
		Else If Action = "theme" Then
			Theme_Click
		End If
	End If
End Sub

Private Sub Language_Click
	Localization.ToggleLanguage
	TitleLabel.Text = Localization.Text(Model.GetTitleKey)
	Dim Sections As List = Model.GetSections
	For Each Section As Map In Sections
		Dim SectionControl As Label = SectionLabels.Get(Section.Get("id"))
		SectionControl.Text = Localization.Text(Section.Get("titleKey"))
		Dim Preferences As List = Section.Get("preferences")
		For Each Pref As Map In Preferences
			Dim Id As String = Pref.Get("id")
			If Pref.Get("type") = "switch" Then
				Dim SwitchLabel As Label = TitleLabels.Get(Id)
				SwitchLabel.Text = Localization.Text(Pref.Get("titleKey"))
			Else If Pref.Get("type") = "checkbox" Then
				Dim Check As CheckBox = Controls.Get(Id)
				Check.Text = Localization.Text(Pref.Get("titleKey"))
			Else If Pref.Get("type") = "label" Then
				Dim InfoLabel As Label = TitleLabels.Get(Id)
				Dim InfoKey As String = Pref.Get("titleKey")
				If Pref.ContainsKey("descriptionKey") Then InfoKey = Pref.Get("descriptionKey")
				InfoLabel.Text = Localization.Text(InfoKey)
			Else If Pref.Get("type") = "action" Then
				Dim ActionButton As Button = ActionButtons.Get(Id)
				ActionButton.Text = Localization.Text(Pref.Get("titleKey"))
			Else
				Dim Title As Label = TitleLabels.Get(Id)
				Title.Text = Localization.Text(Pref.Get("titleKey"))
			End If
			If Pref.Get("type") = "custom" Then
				RefreshCustom(Id, ReadCustom(Id))
			Else If Pref.Get("type") = "choice" Then
				Dim Selector As Spinner = Controls.Get(Id)
				Dim SelectedIndex As Int = Selector.SelectedIndex
				Selector.Clear
				Dim PrefOptions As Map = Pref.Get("options")
				Dim ChoiceItems As List = PrefOptions.Get("items")
				For Each Item As Map In ChoiceItems
					Selector.Add(Localization.Text(Item.Get("titleKey")))
				Next
				Selector.SelectedIndex = SelectedIndex
			End If
		Next
	Next
	RefreshFileButtons
	RefreshRevealIcons
	RefreshButtons
	ApplyThemeB4A
End Sub

Private Sub Theme_Click
	If SubExists(Callback, EventPrefix & "_ThemeToggle") Then
		CallSub(Callback, EventPrefix & "_ThemeToggle")
		Return
	End If
	Theme.Toggle
	RefreshThemeB4A
End Sub

Public Sub SetTheme (Value As PrefsTheme)
	Theme = Value
	If Showing = False Then Return
	RefreshThemeB4A
End Sub

Private Sub RefreshThemeB4A
	ApplyThemeB4A
	For Each Id As String In Controls.Keys
		Dim TypeName As String = ControlTypes.Get(Id)
		If TypeName = "custom" Then RefreshCustom(Id, ReadCustom(Id))
	Next
	RefreshFileButtons
	RefreshRevealIcons
	ApplyUiFonts
End Sub

Private Sub ApplyThemeB4A
	Dim Radius As Int = Max(0, Theme.DialogCornerRadius)
	If Theme.DialogBorderVisible Or Radius > 0 Then
		Dim BorderWidth As Int = 0
		Dim BorderColor As Int = 0
		If Theme.DialogBorderVisible Then
			BorderWidth = Theme.DialogBorderWidth
			BorderColor = Theme.DialogBorderColor
		End If
		Dim CardView As B4XView = Card
		CardView.SetColorAndBorder(Theme.BackgroundColor, BorderWidth, BorderColor, Radius)
	Else
		Card.Color = Theme.BackgroundColor
	End If
	Dim FormPanel As B4XView = Form.Panel
	FormPanel.Color = Theme.BackgroundColor
	TitleLabel.TextColor = Theme.TextColor
	StatusLabel.TextColor = Theme.ErrorTextColor
	For Each SectionId As String In SectionLabels.Keys
		Dim SectionTitle As Label = SectionLabels.Get(SectionId)
		SectionTitle.TextColor = Theme.SecondaryTextColor
	Next
	For Each Id As String In TitleLabels.Keys
		Dim Node As Object = TitleLabels.Get(Id)
		Dim TitleView As B4XView = Node
		If ControlTypes.Get(Id) = "label" Then
			TitleView.TextColor = Theme.SecondaryTextColor
		Else
			TitleView.TextColor = Theme.TextColor
		End If
	Next
	For Each Id As String In Controls.Keys
		If ControlTypes.Get(Id) = "multichoice" Then
			Dim Checks As List = Controls.Get(Id)
			For Each CheckObject As Object In Checks
				ApplyViewFont(CheckObject, False)
			Next
		End If
	Next
	For Each Id As String In Controls.Keys
		Dim TypeName As String = ControlTypes.Get(Id)
		If TypeName = "text" Or TypeName = "number" Or TypeName = "password" Or TypeName = "time" Or TypeName = "datetime" Or TypeName = "multiline" Or TypeName = "date" Or TypeName = "file" Or TypeName = "directory" Then
			Dim Input As EditText = Controls.Get(Id)
			Input.TextColor = Theme.TextColor
		Else If TypeName = "switch" Then
			SetSwitchValue(Id, SwitchStates.GetDefault(Id, False))
		Else If TypeName = "checkbox" Then
			Dim Check As CheckBox = Controls.Get(Id)
			Check.TextColor = Theme.TextColor
		Else If TypeName = "multichoice" Then
			Dim Checks As List = Controls.Get(Id)
			For Each CheckObject As Object In Checks
				Dim ItemCheck As CheckBox = CheckObject
				ItemCheck.TextColor = Theme.TextColor
			Next
		Else If TypeName = "choice" Then
			Dim Selector As Spinner = Controls.Get(Id)
			Selector.TextColor = Theme.TextColor
		End If
	Next
	For Each Id As String In SliderLabels.Keys
		Dim SliderValue As Label = SliderLabels.Get(Id)
		SliderValue.TextColor = Theme.TextColor
	Next
	For Each Id As String In ActionButtons.Keys
		Dim ActionButton As Button = ActionButtons.Get(Id)
		StyleSecondaryButton(ActionButton)
	Next
	For Each Id As String In BrowseButtons.Keys
		Dim BrowseButton As Button = BrowseButtons.Get(Id)
		StyleSecondaryButton(BrowseButton)
	Next
	For Each Id As String In ClearButtons.Keys
		Dim ClearButton As Button = ClearButtons.Get(Id)
		StyleSecondaryButton(ClearButton)
	Next
	For Each Id As String In RevealIcons.Keys
		Dim RevealIcon As Button = RevealIcons.Get(Id)
		RevealIcon.TextColor = Theme.TextColor
	Next
	StyleSecondaryButton(LanguageButton)
	StyleSecondaryButton(ThemeButton)
	StyleSecondaryButton(ResetButton)
	StyleSecondaryButton(CancelButton)
	StylePrimaryButton(SaveButton)
End Sub

Private Sub StyleSecondaryButton (B As Button)
	B.TextColor = Theme.SecondaryButtonTextColor
	Dim V As B4XView = B
	V.SetColorAndBorder(Theme.SecondaryButtonBackgroundColor, 0, 0, 4dip)
End Sub

Private Sub StylePrimaryButton (B As Button)
	B.TextColor = Theme.PrimaryButtonTextColor
	Dim V As B4XView = B
	V.SetColorAndBorder(Theme.AccentColor, 0, 0, 4dip)
End Sub

Private Sub RefreshFileButtons
	For Each ButtonId As String In BrowseButtons.Keys
		Dim BrowseButton As Button = BrowseButtons.Get(ButtonId)
		BrowseButton.Text = Localization.Text("ui.browse")
	Next
End Sub

Private Sub RefreshButtons
	SaveButton.Text = Localization.Text("ui.save")
	CancelButton.Text = Localization.Text("ui.cancel")
	ResetButton.Text = Localization.Text("ui.reset")
	LanguageButton.Text = Localization.Text("ui.language")
	ThemeButton.Text = Localization.Text("ui.theme")
End Sub

Private Sub prefsAction_Click
	Dim ActionButton As Button = Sender
	Dim PreferenceId As String = ActionButton.Tag
	CallSub2(Callback, EventPrefix & "_Action", PreferenceId)
End Sub

Private Sub prefsseek_ValueChanged(Value As Int, UserChanged As Boolean)
	Dim Bar As SeekBar = Sender
	Dim Id As String = Bar.Tag
	If SliderLabels.ContainsKey(Id) = False Then Return
	Dim Minimum As Double = SliderMin.Get(Id)
	Dim Maximum As Double = SliderMax.Get(Id)
	Dim Shown As Double = Minimum + (Maximum - Minimum) * (Value / 1000)
	Dim ValueLabel As Label = SliderLabels.Get(Id)
	ValueLabel.Text = Shown
End Sub

Private Sub prefsbrowse_Click
	Dim Source As Button = Sender
	Dim Id As String = Source.Tag
	Dim Pref As Map = Model.GetPreference(Id)
	If Pref.Get("type") = "directory" Then
		PendingDirId = Id
		CallSub2(Callback, EventPrefix & "_BrowseDirectory", Id)
		Return
	End If
	Dim Options As Map
	Options.Initialize
	If Pref.ContainsKey("options") Then Options = Pref.Get("options")
	PendingFileId = Id
	PendingCopy = False
	If Options.ContainsKey("copyToAppStorage") Then PendingCopy = Options.Get("copyToAppStorage")
	FilePicker.Show(MimeForOptions(Options), Localization.Text(Pref.Get("titleKey")))
End Sub

' Called by the host activity after an Android directory pick completes.
' Stores the tree URI in the pending field; Save commits it like any value.
Public Sub SetDirectoryValue(Uri As String)
	If PendingDirId = "" Then Return
	Dim Field As EditText = Controls.Get(PendingDirId)
	Field.Text = Uri
	PendingDirId = ""
End Sub

Private Sub prefscc_Result(Success As Boolean, Dir As String, FileName As String)
	If PendingFileId = "" Then Return
	Dim Id As String = PendingFileId
	PendingFileId = ""
	If Success = False Then Return
	Try
		Dim Stored As String = Dir
		If FileName <> "" Then Stored = File.Combine(Dir, FileName)
		If PendingCopy Then
			If File.Exists(File.DirInternal, "prefs-files") = False Then File.MakeDir(File.DirInternal, "prefs-files")
			Dim TargetDir As String = File.Combine(File.DirInternal, "prefs-files")
			Dim TargetName As String = TargetFileName(FileName, Id)
			Dim In As InputStream = File.OpenInput(Dir, FileName)
			Dim Out As OutputStream = File.OpenOutput(TargetDir, TargetName, False)
			File.Copy2(In, Out)
			In.Close
			Out.Close
			Stored = File.Combine(TargetDir, TargetName)
		End If
		Dim Field As EditText = Controls.Get(Id)
		Field.Text = Stored
		StatusLabel.Text = ""
	Catch
		Log("File copy failed: " & LastException.Message)
		SetStatus("Could not store the selected file.")
	End Try
End Sub

Private Sub TargetFileName(FileName As String, Id As String) As String
	Dim Name As String = FileName
	Dim Slash As Int = Name.LastIndexOf("/")
	If Slash > -1 Then Name = Name.SubString(Slash + 1)
	Name = Name.Replace(":", "_")
	If Name = "" Then Name = Id
	If Name.IndexOf(".") = -1 Then
		Dim Extension As String = FirstAllowedExtension(Id)
		If Extension <> "" Then
			Name = Name & "." & Extension
		Else
			Name = Name & ".bin"
		End If
	End If
	Return Name
End Sub

Private Sub FirstAllowedExtension(Id As String) As String
	Dim Pref As Map = Model.GetPreference(Id)
	If Pref.ContainsKey("options") = False Then Return ""
	Dim Options As Map = Pref.Get("options")
	If Options.ContainsKey("extensions") = False Then Return ""
	Dim Extensions As List = Options.Get("extensions")
	If Extensions.Size = 0 Then Return ""
	Dim First As String = Extensions.Get(0)
	Return First.ToLowerCase
End Sub

Private Sub MimeForOptions(Options As Map) As String
	If Options.ContainsKey("extensions") = False Then Return "*/*"
	Dim Extensions As List = Options.Get("extensions")
	If Extensions.Size = 0 Then Return "*/*"
	For Each ExtensionObject As Object In Extensions
		Dim Extension As String = ExtensionObject
		If IsImageExtension(Extension) = False Then Return "*/*"
	Next
	Return "image/*"
End Sub

Private Sub IsImageExtension(Extension As String) As Boolean
	Dim Lower As String = Extension.ToLowerCase
	Return Lower = "png" Or Lower = "jpg" Or Lower = "jpeg" Or Lower = "gif" Or Lower = "webp" Or Lower = "bmp"
End Sub

Private Sub CloseOverlay
	Showing = False
	DisposeCustomHandles
	Dim Overlay As B4XView = OverlayPanel
	Overlay.RemoveViewFromParent
	CallSub2(Callback, EventPrefix & "_DialogClosed", Saved)
End Sub

Private Sub SliderToPosition(Value As Object, Minimum As Double, Maximum As Double) As Int
	Dim NumericValue As Double = Value
	If Maximum = Minimum Then Return 0
	Dim Position As Int = (NumericValue - Minimum) / (Maximum - Minimum) * 1000
	If Position < 0 Then Position = 0
	If Position > 1000 Then Position = 1000
	Return Position
End Sub
#End If