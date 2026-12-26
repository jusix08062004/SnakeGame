use raylib::prelude::*;

const EAT_WAV: &[u8] = include_bytes!("../resources/eat.wav");
const GAMEOVER_WAV: &[u8] = include_bytes!("../resources/gameover.wav");
const BG_MP3: &[u8] = include_bytes!("../resources/background.mp3");

struct AudioInner {
    _dev: &'static RaylibAudio,
    eat_sound: Sound<'static>,
    gameover_sound: Sound<'static>,
    bg_music: Music<'static>,
}

pub struct AudioManager {
    inner: Option<AudioInner>,
    pub muted: bool,
}

impl AudioManager {
    pub fn new() -> Self {
        Self {
            inner: None,
            muted: false,
        }
    }

    fn ensure_initialized(&mut self) {
        if self.inner.is_some() {
            return;
        }
        if let Ok(dev) = RaylibAudio::init_audio_device() {
            let dev_ref: &'static RaylibAudio = Box::leak(Box::new(dev));
            let eat_wave = dev_ref
                .new_wave_from_memory(".wav", EAT_WAV)
                .expect("Invalid eat.wav");
            let eat_sound = dev_ref
                .new_sound_from_wave(&eat_wave)
                .expect("Sound creation failed");

            let go_wave = dev_ref
                .new_wave_from_memory(".wav", GAMEOVER_WAV)
                .expect("Invalid gameover.wav");
            let gameover_sound = dev_ref
                .new_sound_from_wave(&go_wave)
                .expect("Sound creation failed");

            let mp3_vec: &'static Vec<u8> = Box::leak(Box::new(BG_MP3.to_vec()));
            let bg_music = dev_ref
                .new_music_from_memory(".mp3", mp3_vec)
                .expect("Invalid background.mp3");

            self.inner = Some(AudioInner {
                _dev: dev_ref,
                eat_sound,
                gameover_sound,
                bg_music,
            });
        }
    }

    pub fn update(&self) {
        if !self.muted {
            if let Some(a) = &self.inner {
                a.bg_music.update_stream();
            }
        }
    }

    pub fn play_eat(&mut self) {
        self.ensure_initialized();
        if !self.muted {
            if let Some(a) = &self.inner {
                a.eat_sound.play();
            }
        }
    }

    pub fn play_gameover(&mut self) {
        self.ensure_initialized();
        if !self.muted {
            if let Some(a) = &self.inner {
                a.gameover_sound.play();
            }
        }
    }

    pub fn start_music(&mut self) {
        self.ensure_initialized();
        if !self.muted {
            if let Some(a) = &self.inner {
                a.bg_music.stop_stream();
                a.bg_music.play_stream();
            }
        }
    }

    pub fn pause_music(&self) {
        if let Some(a) = &self.inner {
            a.bg_music.pause_stream();
        }
    }

    pub fn resume_music(&self) {
        if !self.muted {
            if let Some(a) = &self.inner {
                a.bg_music.resume_stream();
            }
        }
    }

    pub fn stop_music(&self) {
        if let Some(a) = &self.inner {
            a.bg_music.stop_stream();
        }
    }

    pub fn toggle_mute(&mut self) {
        self.muted = !self.muted;
        if let Some(a) = &self.inner {
            if self.muted {
                a.bg_music.pause_stream();
            } else {
                a.bg_music.resume_stream();
            }
        }
    }
}
