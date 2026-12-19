#pragma once

// Swift-visible C bridge into the WinUAE core (implemented in UAEBridge.mm).
void ipaduae_insert_floppy(int drive, const char *path);
void ipaduae_eject_floppy(int drive);
void ipaduae_reset(int hard);
void ipaduae_send_key(int sdl_scancode, int pressed);
void ipaduae_restart_with_config(const char *configpath);
void ipaduae_set_tablet_runtime(int on);
void ipaduae_set_safe_area(int on);
void ipaduae_set_leds(int on);
void ipaduae_set_rtg_accel(int on);
void ipaduae_set_vsync(int on);
void ipaduae_pointer_hover(float nx, float ny);
void ipaduae_set_external_display(int on);
void ipaduae_mouse_button(int button, int pressed);
void ipaduae_set_pen_hover(int active);
void ipaduae_state_op(int slot, int save);
void ipaduae_set_controller(int port, int cd32, int autofire);
const char *ipaduae_controller_name(void);
void ipaduae_set_kbd_joystick(int on);
void ipaduae_set_picture_insets(float bottom, float right);
/* Window corner radii in points: top left, top right, bottom left, bottom right. */
void ipaduae_set_corner_radii(float tl, float tr, float bl, float br);
void ipaduae_set_picture_mode(int mode, int animated);
void ipaduae_set_paused(int on);
void ipaduae_mark_core_running(void);
void ipaduae_set_crt(int level);
int ipaduae_floppy_led_mask(void);
void ipaduae_set_floppy_drives(int count);
int ipaduae_floppy_drives(void);
void ipaduae_set_clipboard_sharing(int on);
int ipaduae_clipboard_sharing(void);
void ipaduae_clipboard_push_text(const char *text);
int ipaduae_clipboard_ready(void);
void ipaduae_clipboard_type_text(const char *text);
int ipaduae_mousehack_alive(void);
void ipaduae_open_debug_log(const char *path);
void ipaduae_set_floppy_speed(int speed);
int ipaduae_floppy_speed(void);
const char *ipaduae_floppy_name(int drive);
void ipaduae_set_cpu_speed_step(int step);
void ipaduae_overlay_touched(void);
void ipaduae_debug_mouse(int kind, float x, float y);
void ipaduae_debug_click_sync(int on);
void ipaduae_log_event(const char *text);
int ipaduae_cpu_speed_step(void);
