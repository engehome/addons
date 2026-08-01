"""Unit tests for ``google_assistant/rootfs/usr/bin/hassio_gassistant.py``."""


class FakeEvent:
    def __init__(self, event_type, args=None):
        self.type = event_type
        self.args = args

    def __str__(self):
        return "FakeEvent({})".format(self.type)


def test_feedback_volume_scaling(gassistant_module):
    module = gassistant_module({"enable": True, "volume": 80})
    # 80% of the 65536 max volume, integer-divided.
    assert module.feedback_volume == 80 * module.PACAT_MAX_VOLUME // 100


def test_play_sound_plays_when_enabled(gassistant_module, monkeypatch):
    module = gassistant_module({"enable": True, "volume": 50})
    calls = []
    monkeypatch.setattr(module.subprocess, "Popen", lambda args: calls.append(args))

    module.play_sound("start_sound.wav")

    assert len(calls) == 1
    args = calls[0]
    assert args[0] == "paplay"
    assert args[1] == "--volume={}".format(module.feedback_volume)
    assert args[2] == "/usr/share/sounds/start_sound.wav"


def test_play_sound_skipped_when_disabled(gassistant_module, monkeypatch):
    module = gassistant_module({"enable": False, "volume": 80})
    calls = []
    monkeypatch.setattr(module.subprocess, "Popen", lambda args: calls.append(args))

    module.play_sound("start_sound.wav")

    assert calls == []


def test_play_sound_skipped_when_volume_zero(gassistant_module, monkeypatch):
    module = gassistant_module({"enable": True, "volume": 0})
    calls = []
    monkeypatch.setattr(module.subprocess, "Popen", lambda args: calls.append(args))

    module.play_sound("start_sound.wav")

    assert calls == []


def test_process_event_turn_started_plays_start_sound(gassistant_module, monkeypatch):
    module = gassistant_module({"enable": True, "volume": 80})
    played = []
    monkeypatch.setattr(module, "play_sound", lambda f: played.append(f))

    event = FakeEvent(module.EventType.ON_CONVERSATION_TURN_STARTED)
    module.process_event(event)

    assert played == ["start_sound.wav"]


def test_process_event_speech_finished_plays_end_sound(gassistant_module, monkeypatch):
    module = gassistant_module({"enable": True, "volume": 80})
    played = []
    monkeypatch.setattr(module, "play_sound", lambda f: played.append(f))

    event = FakeEvent(module.EventType.ON_RECOGNIZING_SPEECH_FINISHED)
    module.process_event(event)

    assert played == ["end_sound.wav"]


def test_process_event_other_event_plays_nothing(gassistant_module, monkeypatch):
    module = gassistant_module({"enable": True, "volume": 80})
    played = []
    monkeypatch.setattr(module, "play_sound", lambda f: played.append(f))

    event = FakeEvent(
        module.EventType.ON_CONVERSATION_TURN_FINISHED,
        args={"with_follow_on_turn": False},
    )
    module.process_event(event)

    assert played == []


def test_process_event_handles_unicode_print_error(gassistant_module, monkeypatch, capsys):
    module = gassistant_module({"enable": False, "volume": 0})

    class ExplodingEvent(FakeEvent):
        def __str__(self):
            raise UnicodeEncodeError("utf-8", "", 0, 1, "boom")

    event = ExplodingEvent(module.EventType.ON_CONVERSATION_TURN_FINISHED, args=None)
    # Should not raise despite the print() failure.
    module.process_event(event)

    out = capsys.readouterr().out
    assert "Can't print event" in out
