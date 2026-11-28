import pytest
from basedpl import bpl
from rustymath import timing


@pytest.fixture(autouse=True, scope='session')
def shared_timing_lock():
    "Hold the timing lock shared for the whole run, as builds do. A timing then never shares the machine with the tests."
    with timing(shared=True): yield


@pytest.fixture(autouse=True)
def cleared_workspace():
    bpl(']clear')
    bpl.timeout = None
