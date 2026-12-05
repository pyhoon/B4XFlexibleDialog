B4J=true
Group=Classes
ModulesStructureVersion=1
Type=Class
Version=10.7
@EndOfDesignText@
Sub Class_Globals
	Private DarkMode As Boolean
	Public BackgroundColor As Int
	Public TextColor As Int
	Public SecondaryTextColor As Int
	Public ErrorTextColor As Int
	Public AccentColor As Int
	Public InputBackgroundColor As Int
	Public InputBorderColor As Int
	' Off-state track colour for switch preferences. Keep it distinct from
	' BackgroundColor so the track stays visible in dark mode.
	Public SwitchTrackColor As Int
	Public SecondaryButtonBackgroundColor As Int
	Public SecondaryButtonTextColor As Int
	Public PrimaryButtonTextColor As Int
	Public RowSpacing As Int
	Public SectionSpacing As Int
	Public ButtonStyle As String
	' Control focus behaviour. Set these on the theme object returned by
	' GetTheme before Show/CreatePage (B4J renderers):
	'   FocusEnabled             - controls can receive keyboard focus (Tab navigation).
	'   FocusRingVisible         - draw the accent border/faint halo around the focused control.
	'   SwitchFocusRingVisible   - draw the focus ring for switch preferences (others unaffected).
	Public FocusEnabled As Boolean
	Public FocusRingVisible As Boolean
	Public SwitchFocusRingVisible As Boolean
	' CheckboxFocusRingVisible - draw the focus ring for checkbox preferences only.
	Public CheckboxFocusRingVisible As Boolean
	' Modal dialog frame and header close button.
	'   DialogBorder*           - outer border of the modal dialog (B4J root and B4A card).
	'   HeaderClose*            - the X button's glyph, font, and focus ring (B4J header).
	Public DialogBorderVisible As Boolean
	Public DialogBorderWidth As Int
	Public DialogBorderColor As Int
	Public DialogCornerRadius As Int
	Public HeaderCloseFocusRingVisible As Boolean
	Public HeaderCloseText As String
	Public HeaderCloseFontFamily As String
	Public HeaderCloseFontSize As Int
	' Header bar colours (default = secondary button colours).
	Public HeaderBackgroundColor As Int
	Public HeaderTextColor As Int
	' Optional custom UI font. Assign a B4J Font (fx.LoadFont / fx.CreateFont)
	' or a B4A Typeface (Typeface.LoadFromAssets / Typeface.Create). Null keeps
	' the platform font. UiFontSize > 0 also overrides label/input/button text
	' sizes; 0 keeps each control's current size. Material Icons controls are
	' never changed.
	Public UiFont As Object
	Public UiFontSize As Int
	' Makes the modal/page bottom action buttons (Save/Cancel/Reset and the
	' dialog's Language/Theme toggles) bold.
	Public ButtonBold As Boolean
End Sub

Public Sub Initialize(Dark As Boolean)
	ApplyTheme(Dark)
	RowSpacing = 12
	SectionSpacing = 18
	ButtonStyle = "-fx-font-weight: bold;"
	FocusEnabled = True
	FocusRingVisible = True
	SwitchFocusRingVisible = True
	CheckboxFocusRingVisible = True
	DialogBorderVisible = False
	DialogBorderWidth = 1
	DialogBorderColor = InputBorderColor
	DialogCornerRadius = 0
	HeaderCloseFocusRingVisible = False
	HeaderCloseText = "X"
	HeaderCloseFontFamily = ""
	HeaderCloseFontSize = 18
	HeaderBackgroundColor = SecondaryButtonBackgroundColor
	HeaderTextColor = SecondaryButtonTextColor
	UiFont = Null
	UiFontSize = 0
	ButtonBold = False
End Sub

Private Sub ApplyTheme(Dark As Boolean)
	DarkMode = Dark
	If Dark Then
		BackgroundColor = -13619152
		TextColor = -986896
		SecondaryTextColor = -5197648
		ErrorTextColor = -7697792
		AccentColor = -7686920
		InputBackgroundColor = -12434878
		InputBorderColor = -9408400
		SwitchTrackColor = -9408400
		SecondaryButtonBackgroundColor = -12040120
		SecondaryButtonTextColor = -986896
		PrimaryButtonTextColor = -14671580
	Else
		BackgroundColor = -1
		TextColor = -14540254
		SecondaryTextColor = -10066330
		ErrorTextColor = -4645860
		AccentColor = -14856488
		InputBackgroundColor = -1
		InputBorderColor = -6381922
		SwitchTrackColor = -6381922
		SecondaryButtonBackgroundColor = -1710101
		SecondaryButtonTextColor = -14735049
		PrimaryButtonTextColor = -1
	End If
End Sub

Public Sub IsDark As Boolean
	Return DarkMode
End Sub

Public Sub Toggle
	' 2026-12-03: keep the host's brand accent (and its button text colour) when
	' switching light/dark, instead of resetting to the library defaults.
	Dim KeepAccent As Int = AccentColor
	Dim KeepPrimaryText As Int = PrimaryButtonTextColor
	If IsDark Then
		ApplyTheme(False)
	Else
		ApplyTheme(True)
	End If
	AccentColor = KeepAccent
	PrimaryButtonTextColor = KeepPrimaryText
	' The header follows the mode, like the secondary buttons, so the title and
	' X stay legible after a toggle.
	HeaderBackgroundColor = SecondaryButtonBackgroundColor
	HeaderTextColor = SecondaryButtonTextColor
End Sub
