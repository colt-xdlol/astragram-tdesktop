from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[3]
source = (root / 'Telegram/SourceFiles/data/data_peer.cpp').read_text(encoding='utf-8')
start = source.index('PeerData *PeerFromInputMTP(')
end = source.index('\nUserData *UserFromInputMTP(', start)
function = source[start:end]
test = Path(__file__).with_name('input_peer.cpp.in').read_text(encoding='utf-8')
with tempfile.TemporaryDirectory() as temporary:
    directory = Path(temporary)
    cpp = directory / 'input_peer.cpp'
    cpp.write_text(test.replace('@FUNCTION@', function), encoding='utf-8')
    subprocess.run(['cl', '/nologo', '/std:c++20', '/EHsc', '/W4', '/WX',
                    '/wd4100', str(cpp), '/Fe:input_peer.exe'], cwd=directory, check=True)
    subprocess.run([str(directory / 'input_peer.exe')], cwd=directory, check=True)
print('Input peer regression: zero IDs rejected; valid peers, access hashes and self preserved')
