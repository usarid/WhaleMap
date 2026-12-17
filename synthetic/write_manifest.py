"""Write manifest.json for Posit Connect Cloud from renv.lock, without network.

Run from the repo root after changing files or renv.lock:  python3 synthetic/write_manifest.py
(rsconnect::writeManifest() does the same but needs CRAN access.)
"""
import json, hashlib, os, subprocess

lock = json.load(open('renv.lock'))
packages = {}
for name, d in lock['Packages'].items():
    # renv 1.x stores Depends/Imports/etc. as lists; manifest DESCRIPTION fields must be strings
    desc = {k: (', '.join(v) if isinstance(v, list) else str(v)) for k, v in d.items()
            if k not in ('Source', 'Requirements', 'Hash', 'RemoteType')}
    desc['Repository'] = 'CRAN'
    packages[name] = {"Source": "CRAN", "Repository": "https://cloud.r-project.org", "description": desc}

tracked = subprocess.check_output(['git', 'ls-files', '--cached', '--others', '--exclude-standard']).decode().split()
skip_dirs = ('renv/', 'dev/', 'paper/', 'requests/')
skip_files = ('manifest.json', '.Rprofile', 'renv.lock')
files = {f: {"checksum": hashlib.md5(open(f, 'rb').read()).hexdigest()}
         for f in sorted(tracked)
         if os.path.isfile(f) and not f.startswith(skip_dirs) and f not in skip_files}

manifest = {
    "version": 1, "locale": "en_US", "platform": lock["R"]["Version"],
    "metadata": {"appmode": "shiny", "primary_rmd": None, "primary_html": None,
                 "content_category": None, "has_parameters": False},
    "packages": packages, "files": files, "users": None,
}
json.dump(manifest, open('manifest.json', 'w'), indent=2)
print(f"manifest.json: {len(packages)} packages, {len(files)} files")
