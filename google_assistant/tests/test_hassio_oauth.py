"""Unit tests for ``google_assistant/rootfs/usr/bin/hassio_oauth.py``."""
import json

import pytest


USER_DATA = {
    "client_id": "client-id-value",
    "client_secret": "client-secret-value",
    "auth_uri": "https://accounts.example/o/oauth2/auth",
    "token_uri": "https://oauth2.example/token",
}


def _make_site(oauth_module, cred_file):
    return oauth_module.oauth2Site(dict(USER_DATA), cred_file)


def test_init_configures_oauth_session(oauth_module, tmp_path):
    cred_file = tmp_path / "creds.json"
    site = _make_site(oauth_module, cred_file)

    assert site.cred_file is cred_file
    assert site.user_data["client_id"] == "client-id-value"

    session = site.oauth2
    assert session.client_id == "client-id-value"
    assert session.redirect_uri == "urn:ietf:wg:oauth:2.0:oob"
    assert "assistant-sdk-prototype" in session.scope

    # authorization_url is requested with offline access + consent prompt.
    url, kwargs = session.authorization_url_calls[0]
    assert url == USER_DATA["auth_uri"]
    assert kwargs == {"access_type": "offline", "prompt": "consent"}
    assert site.auth_url == "https://auth.example/authorize"


def test_index_renders_auth_url_and_headers(oauth_module, tmp_path):
    site = _make_site(oauth_module, tmp_path / "creds.json")

    html = site.index()

    assert site.auth_url in html
    assert 'action="token"' in html
    assert "/static/css/style.css" in html  # from HEADERS


def test_token_success_writes_credentials_file(oauth_module, tmp_path, monkeypatch):
    # Avoid the background exit thread doing real work / sleeping.
    monkeypatch.setattr(oauth_module.threading, "Thread", lambda *a, **k:
                        type("T", (), {"start": lambda self: None})())

    cred_file = tmp_path / "creds.json"
    site = _make_site(oauth_module, cred_file)

    html = site.token("the-auth-code")

    session = site.oauth2
    token_uri, kwargs = session.fetch_token_calls[0]
    assert token_uri == USER_DATA["token_uri"]
    assert kwargs == {
        "client_secret": USER_DATA["client_secret"],
        "code": "the-auth-code",
    }

    assert cred_file.exists()
    saved = json.loads(cred_file.read_text())
    assert saved["refresh_token"] == "refresh-token-value"
    assert saved["token_uri"] == USER_DATA["token_uri"]
    assert saved["client_id"] == USER_DATA["client_id"]
    assert saved["client_secret"] == USER_DATA["client_secret"]
    assert "Setup completed." in html


def test_token_failure_redirects_and_skips_write(oauth_module, tmp_path):
    cred_file = tmp_path / "creds.json"
    site = _make_site(oauth_module, cred_file)
    site.oauth2.fetch_token_exception = ValueError("bad code")

    with pytest.raises(oauth_module.cherrypy.HTTPRedirect) as excinfo:
        site.token("bad-code")

    assert excinfo.value.url == "/"
    assert not cred_file.exists()


def test_hide_access_logs_removes_all_handlers(oauth_module):
    removed = []

    class FakeHandler:
        pass

    class FakeAccessLog:
        def __init__(self):
            self.handlers = [FakeHandler(), FakeHandler()]

        def removeHandler(self, handler):
            removed.append(handler)
            self.handlers.remove(handler)

    fake_log = FakeAccessLog()
    oauth_module.cherrypy.log.access_log = fake_log

    oauth_module.hide_access_logs()

    assert fake_log.handlers == []
    assert len(removed) == 2


def test_exit_app_stops_engine(oauth_module, monkeypatch):
    monkeypatch.setattr(oauth_module.time, "sleep", lambda *_: None)
    calls = []
    oauth_module.cherrypy.engine.exit = lambda: calls.append("exit")

    site = _make_site(oauth_module, "unused")
    site.exit_app()

    assert calls == ["exit"]
