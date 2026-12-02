@define-color accent_color {{primary}};
@define-color accent_fg_color {{bg}};
@define-color accent_bg_color {{primary}};
@define-color window_bg_color {{bg}};
@define-color window_fg_color {{onSurface}};
@define-color headerbar_bg_color {{surface}};
@define-color headerbar_fg_color {{onSurface}};
@define-color popover_bg_color {{surfaceHigh}};
@define-color popover_fg_color {{onSurface}};
@define-color view_bg_color {{bg}};
@define-color view_fg_color {{onSurface}};
@define-color card_bg_color {{surface}};
@define-color card_fg_color {{onSurface}};
@define-color sidebar_bg_color {{surface}};
@define-color sidebar_fg_color {{onSurface}};
@define-color sidebar_border_color {{surfaceHigh}};
@define-color sidebar_backdrop_color {{surface}};
@define-color theme_selected_bg_color alpha({{primary}}, 0.22);
@define-color theme_selected_fg_color {{primary}};

@import 'colors.css';

/* Nemo window & sidebar theme sync */
.nemo-window .sidebar,
.nemo-window placessidebar {
    background-color: {{surface}};
    color: {{onSurface}};
}

.nemo-window .view,
.nemo-window iconview,
.nemo-window treeview.view {
    background-color: {{bg}};
    color: {{onSurface}};
}

.nemo-window .view:selected,
.nemo-window placessidebar row:selected {
    background-color: alpha({{primary}}, 0.22);
    color: {{primary}};
}

.nemo-window toolbar.primary-toolbar,
.nemo-window headerbar {
    background-color: {{surface}};
    color: {{onSurface}};
    border-bottom: 1px solid {{surfaceHigh}};
}

.nemo-window statusbar {
    background-color: {{surface}};
    color: {{onSurfaceVar}};
    border-top: 1px solid {{surfaceHigh}};
}
