@_:
    just --list --unsorted

vps-setup-private-directory := "vps-setup-private"

[group("lifecycle")]
vps-setup-private:
    # First: `git submodule add --force --branch main git@github.com:daniel-mizsak/vps-setup-private.git vps-setup-private`
    git submodule update --init --remote {{ vps-setup-private-directory }}
    ln -sfn {{ vps-setup-private-directory }}/.env.op .env.op
    ln -sfn ../{{ vps-setup-private-directory }}/ansible/inventory.initial.ini ansible/inventory.initial.ini
    ln -sfn ../{{ vps-setup-private-directory }}/ansible/inventory.provision.ini ansible/inventory.provision.ini

[group("lifecycle")]
clean:
    rm -rf \
        .ansible \
        megalinter-reports \
        .venv
    find . -type f -name ".DS_Store" -delete

[group("lifecycle")]
install *args:
    uv sync --all-groups {{ args }}

[group("lifecycle")]
upgrade:
    just install --upgrade

[group("lifecycle")]
fresh: clean install

[group("qa")]
lint-yaml:
    uv run --locked yamllint --config-file .github/linters/.yamllint.yml --strict .

[group("qa")]
[working-directory("ansible")]
lint-ansible:
    uv run --locked ansible-lint --config-file ../.github/linters/.ansible-lint.yml

[group("qa")]
[working-directory("ansible")]
test *args:
    uv run --locked molecule test {{ args }}

[group("qa")]
check-all: lint-yaml lint-ansible test

[group("qa")]
megalinter:
    just clean
    trap 'just install' EXIT; npx mega-linter-runner --flavor ci_light --env "MEGALINTER_CONFIG=.github/linters/.megalinter.yml"

[group("qa")]
prek:
    uv run --locked prek run --all-files

[confirm("Run ansible initial? (y/N)")]
[group("run")]
[working-directory("ansible")]
ansible-initial:
    op run --env-file="../.env.op" --no-masking -- uv run --locked ansible-playbook --inventory inventory.initial.ini playbook.yml

[confirm("Run ansible provision? (y/N)")]
[group("run")]
[working-directory("ansible")]
ansible-provision:
    op run --env-file="../.env.op" --no-masking -- uv run --locked ansible-playbook --inventory inventory.provision.ini playbook.yml
