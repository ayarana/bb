#!/bin/bash
# Instala o kit de bug bounty (ferramentas Go + afins) dentro do WSL/Ubuntu.
# Rodar dentro do WSL: bash install-wsl.sh
# pode rodar de novo sem problema se algo falhar no meio.

set -uo pipefail 

echo "== Dependencias do sistema =="
sudo apt update
sudo apt install -y build-essential git gcc make curl unzip jq

echo "== Go (versao atual, a do apt costuma ser antiga) =="
if ! command -v go >/dev/null 2>&1 || [[ "$(go version)" != *"go1.2"* ]]; then
    curl -sL https://go.dev/dl/go1.23.4.linux-amd64.tar.gz -o /tmp/go.tar.gz
    sudo rm -rf /usr/local/go
    sudo tar -C /usr/local -xzf /tmp/go.tar.gz
fi
grep -q '/usr/local/go/bin' ~/.bashrc || echo 'export PATH=$PATH:/usr/local/go/bin:$HOME/go/bin' >> ~/.bashrc
export PATH=$PATH:/usr/local/go/bin:$HOME/go/bin

echo "== massdns (compilado do fonte, nao tem build pra Windows, so Linux/WSL) =="
if ! command -v massdns >/dev/null 2>&1; then
    git clone --depth=1 -q https://github.com/blechschmidt/massdns.git /tmp/massdns
    (cd /tmp/massdns && make && sudo cp bin/massdns /usr/local/bin/massdns)
fi

echo "== Ferramentas Go (maioria instala direto, go baixa a toolchain certa sozinho) =="
GO_TOOLS=(
  "github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest"
  "github.com/projectdiscovery/httpx/cmd/httpx@latest"
  "github.com/projectdiscovery/nuclei/v3/cmd/nuclei@latest"
  "github.com/projectdiscovery/katana/cmd/katana@latest"
  "github.com/projectdiscovery/naabu/v2/cmd/naabu@latest"
  "github.com/projectdiscovery/dnsx/cmd/dnsx@latest"
  "github.com/ffuf/ffuf/v2@latest"
  "github.com/lc/gau/v2/cmd/gau@latest"
  "github.com/tomnomnom/waybackurls@latest"
  "github.com/hahwul/dalfox/v2@latest"
  "github.com/sensepost/gowitness@latest"
  "github.com/tomnomnom/anew@latest"
  "github.com/tomnomnom/qsreplace@latest"
  "github.com/tomnomnom/unfurl@latest"
  "github.com/lc/subjs@latest"
  "github.com/projectdiscovery/interactsh/cmd/interactsh-client@latest"
  "github.com/tomnomnom/gf@latest"
  "github.com/d3mondev/puredns/v2@latest"
  "github.com/projectdiscovery/shuffledns/cmd/shuffledns@latest"
)
for t in "${GO_TOOLS[@]}"; do
    echo "-- go install $t"
    go install "$t" || echo "   FALHOU: $t"
done

echo "== amass (modulo as vezes muda de versao major, tenta v5 e cai pra v4) =="
go install github.com/owasp-amass/amass/v5/cmd/amass@master \
  || go install github.com/owasp-amass/amass/v4/cmd/amass@master \
  || echo "   FALHOU: amass"

echo "== trufflehog (binario pronto -- go install quebra por causa de 'replace' no go.mod do projeto) =="
if ! command -v trufflehog >/dev/null 2>&1; then
    TH_VERSION=$(curl -sL https://api.github.com/repos/trufflesecurity/trufflehog/releases/latest | jq -r .tag_name | sed 's/^v//')
    curl -sL "https://github.com/trufflesecurity/trufflehog/releases/download/v${TH_VERSION}/trufflehog_${TH_VERSION}_linux_amd64.tar.gz" -o /tmp/trufflehog.tar.gz
    mkdir -p /tmp/trufflehog_x && tar xzf /tmp/trufflehog.tar.gz -C /tmp/trufflehog_x
    cp /tmp/trufflehog_x/trufflehog ~/go/bin/ && chmod +x ~/go/bin/trufflehog
fi

echo "== findomain (binario pronto -- e Rust, nao Go) =="
if ! command -v findomain >/dev/null 2>&1; then
    curl -sL https://github.com/Edu4rdSHL/findomain/releases/latest/download/findomain-linux.zip -o /tmp/findomain.zip
    unzip -oq /tmp/findomain.zip -d /tmp/findomain_x
    chmod +x /tmp/findomain_x/findomain
    mv /tmp/findomain_x/findomain ~/go/bin/
fi

echo "== sqlmap =="
if [ -d ~/sqlmap ]; then
    (cd ~/sqlmap && git pull -q)
else
    git clone --depth=1 -q https://github.com/sqlmapproject/sqlmap.git ~/sqlmap
fi

echo "== nuclei-templates (local no WSL, mais rapido que acessar via /mnt/c) =="
nuclei -update-templates -ud ~/nuclei-templates -silent 2>&1 | tail -3

echo "== padroes do gf (comunidade) =="
[ -d ~/.gf ] || git clone --depth=1 -q https://github.com/1ndianl33t/Gf-Patterns ~/.gf

echo "== lista de resolvers DNS publicos =="
curl -sL https://raw.githubusercontent.com/trickest/resolvers/main/resolvers.txt -o ~/resolvers.txt

echo "== wordlists (SecLists, so os arquivos usados aqui) =="
mkdir -p ~/wordlists
SECLISTS_BASE="https://raw.githubusercontent.com/danielmiessler/SecLists/master"
declare -A WL=(
  ["common.txt"]="Discovery/Web-Content/common.txt"
  ["big.txt"]="Discovery/Web-Content/big.txt"
  ["raft-medium-directories.txt"]="Discovery/Web-Content/raft-medium-directories.txt"
  ["raft-medium-files.txt"]="Discovery/Web-Content/raft-medium-files.txt"
  ["api-endpoints.txt"]="Discovery/Web-Content/api/api-endpoints.txt"
  ["burp-parameter-names.txt"]="Discovery/Web-Content/burp-parameter-names.txt"
  ["subdomains-top1million-5000.txt"]="Discovery/DNS/subdomains-top1million-5000.txt"
  ["subdomains-top1million-20000.txt"]="Discovery/DNS/subdomains-top1million-20000.txt"
  ["dns-Jhaddix.txt"]="Discovery/DNS/dns-Jhaddix.txt"
  ["quickhits.txt"]="Discovery/Web-Content/quickhits.txt"
)
for nome in "${!WL[@]}"; do
  [ -f ~/wordlists/"$nome" ] || curl -sL "$SECLISTS_BASE/${WL[$nome]}" -o ~/wordlists/"$nome"
done

echo ""
echo "=== CONFERINDO TUDO ==="
for t in subfinder httpx nuclei katana naabu dnsx ffuf gau waybackurls dalfox gowitness anew qsreplace unfurl subjs trufflehog interactsh-client gf amass findomain puredns shuffledns massdns; do
    if command -v "$t" >/dev/null 2>&1; then
        echo "OK     $t"
    else
        echo "FALTOU $t"
    fi
done
