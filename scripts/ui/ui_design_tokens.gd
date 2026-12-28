class_name UIDesignTokens
extends RefCounted
## KUSINA KATHA — BUHAY KARINDERYA visual design system tokens.
## Warm tropical Filipino afternoon palette, touch-safe dimensions (>= 56px), and elevation styles.

# Primary Brand Colors (Warm Terracotta & Mango Gold)
const COLOR_PRIMARY_TERRACOTTA: Color = Color("#D95D24")
const COLOR_PRIMARY_DEEP: Color = Color("#9E3810")
const COLOR_SECONDARY_MANGO: Color = Color("#F4A92F")
const COLOR_ACCENT_PANDAN: Color = Color("#2E8B57")
const COLOR_ACCENT_CALAMANSI: Color = Color("#88B02B")
const COLOR_ALERT_SILI: Color = Color("#C93824")

# Surfaces & Panels (Warm Capiz Cream & Varnished Narra Wood)
const COLOR_SURFACE_CREAM: Color = Color("#FFF8EC")
const COLOR_SURFACE_CARD: Color = Color("#FFFDF7")
const COLOR_SURFACE_WOOD_DARK: Color = Color("#4A2511")
const COLOR_SURFACE_WOOD_MID: Color = Color("#7A4322")
const COLOR_TEXT_INK: Color = Color("#2F180B")
const COLOR_TEXT_MUTED: Color = Color("#75533E")
const COLOR_TEXT_ON_DARK: Color = Color("#FFF9EE")

# Geometry, Spacing & Mobile Ergonomics (1920x1080 reference)
const CORNER_RADIUS_PANEL: int = 20
const CORNER_RADIUS_CARD: int = 16
const CORNER_RADIUS_BUTTON: int = 14
const CORNER_RADIUS_PILL: int = 28

const MIN_TOUCH_TARGET_PX: int = 56
const SPACING_XS: int = 6
const SPACING_SM: int = 12
const SPACING_MD: int = 20
const SPACING_LG: int = 28
const SPACING_XL: int = 40

# Typography Scale
const FONT_SIZE_TITLE: int = 34
const FONT_SIZE_HEADING: int = 24
const FONT_SIZE_BODY: int = 19
const FONT_SIZE_CAPTION: int = 15

# UI Motion Conventions
const ANIM_BUTTON_PRESS_SEC: float = 0.09
const ANIM_PANEL_SLIDE_SEC: float = 0.22
