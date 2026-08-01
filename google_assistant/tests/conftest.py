"""Shared pytest fixtures and third-party dependency stubs.

The Google Assistant add-on ships two Python scripts under
``rootfs/usr/bin``. They import heavy, hardware-/network-oriented third party
packages (``cherrypy``, ``requests_oauthlib`` and the Google Assistant SDK)
that are neither installed in CI nor importable in a unit-test context.

To exercise the scripts' own logic in isolation we register lightweight stub
modules in :data:`sys.modules` before importing the scripts, and load each
script from its file path with a controlled ``sys.argv``.
"""
import importlib.util
import json
import sys
import types
from pathlib import Path

import pytest

BIN_DIR = Path(__file__).resolve().parent.parent / "rootfs" / "usr" / "bin"


# ---------------------------------------------------------------------------
# Third-party dependency stubs
# ---------------------------------------------------------------------------
class FakeHTTPRedirect(Exception):
    """Stand-in for ``cherrypy.HTTPRedirect``."""

    def __init__(self, url):
        super().__init__(url)
        self.url = url


class FakeOAuth2Session:
    """Minimal, inspectable replacement for ``OAuth2Session``.

    Instances record the arguments they are constructed/called with so tests
    can make assertions, and expose knobs to simulate success/failure of
    :meth:`fetch_token`.
    """

    instances = []

    def __init__(self, client_id, redirect_uri=None, scope=None):
        self.client_id = client_id
        self.redirect_uri = redirect_uri
        self.scope = scope
        self.authorization_url_calls = []
        self.fetch_token_calls = []
        self.fetch_token_exception = None
        self.token = {
            "access_token": "access-token-value",
            "refresh_token": "refresh-token-value",
        }
        FakeOAuth2Session.instances.append(self)

    def authorization_url(self, url, **kwargs):
        self.authorization_url_calls.append((url, kwargs))
        return "https://auth.example/authorize", "state-token"

    def fetch_token(self, token_uri, **kwargs):
        self.fetch_token_calls.append((token_uri, kwargs))
        if self.fetch_token_exception is not None:
            raise self.fetch_token_exception


class FakeCredentials:
    """Replacement for ``google.oauth2.credentials.Credentials``."""

    def __init__(self, token=None, refresh_token=None, token_uri=None,
                 client_id=None, client_secret=None, scopes=None, **kwargs):
        self.token = token
        self.refresh_token = refresh_token
        self.token_uri = token_uri
        self.client_id = client_id
        self.client_secret = client_secret
        self.scopes = scopes
        self.extra = kwargs


class FakeEventType:
    """Enumeration-like stand-in for ``EventType``."""

    ON_CONVERSATION_TURN_STARTED = "ON_CONVERSATION_TURN_STARTED"
    ON_RECOGNIZING_SPEECH_FINISHED = "ON_RECOGNIZING_SPEECH_FINISHED"
    ON_CONVERSATION_TURN_FINISHED = "ON_CONVERSATION_TURN_FINISHED"


def _install_stub_modules():
    """Register stub third-party modules in :data:`sys.modules`."""
    # cherrypy -----------------------------------------------------------
    cherrypy = types.ModuleType("cherrypy")
    cherrypy.expose = lambda func: func  # decorator is a no-op
    cherrypy.HTTPRedirect = FakeHTTPRedirect
    cherrypy.log = types.SimpleNamespace(access_log=None)

    def _log(*args, **kwargs):
        return None

    _log.access_log = None
    cherrypy.log = _log
    cherrypy.engine = types.SimpleNamespace(exit=lambda: None)
    cherrypy.config = types.SimpleNamespace(update=lambda *a, **k: None)
    cherrypy.quickstart = lambda *a, **k: None

    # requests_oauthlib --------------------------------------------------
    requests_oauthlib = types.ModuleType("requests_oauthlib")
    requests_oauthlib.OAuth2Session = FakeOAuth2Session

    # google.oauth2.credentials -----------------------------------------
    google = types.ModuleType("google")
    google.__path__ = []
    google_oauth2 = types.ModuleType("google.oauth2")
    google_oauth2.__path__ = []
    google_oauth2_credentials = types.ModuleType("google.oauth2.credentials")
    google_oauth2_credentials.Credentials = FakeCredentials
    google_oauth2.credentials = google_oauth2_credentials
    google.oauth2 = google_oauth2

    # google.assistant.library ------------------------------------------
    google_assistant = types.ModuleType("google.assistant")
    google_assistant.__path__ = []
    library = types.ModuleType("google.assistant.library")
    library.__path__ = []
    library.Assistant = object
    event_mod = types.ModuleType("google.assistant.library.event")
    event_mod.EventType = FakeEventType
    device_helpers = types.ModuleType("google.assistant.library.device_helpers")
    device_helpers.register_device = lambda *a, **k: None
    library.event = event_mod
    library.device_helpers = device_helpers
    google_assistant.library = library
    google.assistant = google_assistant

    modules = {
        "cherrypy": cherrypy,
        "requests_oauthlib": requests_oauthlib,
        "google": google,
        "google.oauth2": google_oauth2,
        "google.oauth2.credentials": google_oauth2_credentials,
        "google.assistant": google_assistant,
        "google.assistant.library": library,
        "google.assistant.library.event": event_mod,
        "google.assistant.library.device_helpers": device_helpers,
    }
    return modules


def _load_module(module_name, filename, argv):
    """Load a script from ``BIN_DIR`` with stubbed deps and a given argv."""
    stubs = _install_stub_modules()
    saved_modules = {name: sys.modules.get(name) for name in stubs}
    saved_argv = sys.argv
    sys.modules.update(stubs)
    sys.argv = argv
    # Ensure a clean import even if the module was imported before.
    sys.modules.pop(module_name, None)
    try:
        spec = importlib.util.spec_from_file_location(
            module_name, BIN_DIR / filename
        )
        module = importlib.util.module_from_spec(spec)
        sys.modules[module_name] = module
        spec.loader.exec_module(module)
        return module
    finally:
        sys.argv = saved_argv
        sys.modules.pop(module_name, None)
        for name, original in saved_modules.items():
            if original is None:
                sys.modules.pop(name, None)
            else:
                sys.modules[name] = original


@pytest.fixture(autouse=True)
def _reset_oauth_instances():
    FakeOAuth2Session.instances = []
    yield
    FakeOAuth2Session.instances = []


@pytest.fixture
def oauth_module():
    """Import ``hassio_oauth`` with stubbed dependencies."""
    return _load_module("hassio_oauth", "hassio_oauth.py", ["hassio_oauth.py"])


@pytest.fixture
def gassistant_module():
    """Import ``hassio_gassistant`` with a default (disabled) feedback config.

    ``hassio_gassistant`` reads ``sys.argv[4]`` at import time, so a JSON
    feedback payload must be present in ``argv``.
    """
    def _factory(feedback):
        argv = [
            "hassio_gassistant.py",
            "cred.json",
            "project-id",
            "model-id",
            json.dumps(feedback),
        ]
        return _load_module("hassio_gassistant", "hassio_gassistant.py", argv)

    return _factory
