"""Maintained regression entry: affected installer contracts, then product regressions."""
from pathlib import Path
import argparse
import os
import subprocess
import sys


def run(repo,config=None,integration_only=False):
    import publication
    from release_integration import require_policy
    config=config or publication.load_config(repo)
    require_policy(config)
    command=[sys.executable,'-X','utf8','-B','Development/release_integration.py','--repo',str(repo)]
    cohort=os.environ.get('WOTLK_INTEGRATION_COHORT')
    if cohort:command+=['--cohort',cohort]
    subprocess.run(command,cwd=repo,check=True)
    if not integration_only:
        for command in config.get('tests',[]):
            subprocess.run([sys.executable,'-X','utf8','-B',*command],cwd=repo,check=True)


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--repo',type=Path,default=Path(__file__).resolve().parent.parent)
    parser.add_argument('--integration-only',action='store_true')
    args=parser.parse_args()
    run(args.repo, integration_only=args.integration_only)
