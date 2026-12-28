#!/bin/bash
# Installe un agent Wazuh sur Debian et le relie au serveur
# Usage : sudo bash agent-debian.sh 192.168.56.30 4.14.12-1
serveur=$1
version=$2
nom=$(hostname | tr a-z A-Z)
cle=/usr/share/keyrings/wazuh.gpg

echo "[1/4] Liaison vers $serveur"
for port in 1514 1515; do
  timeout 5 bash -c "</dev/tcp/$serveur/$port" 2>/dev/null && echo "  port $port : ouvert" || { echo "ARRET : port $port ferme, verifie la regle pfSense"; exit 1; }
done

echo "[2/4] Depot officiel"
apt-get install -y -qq gnupg curl >/dev/null
curl -fsS https://packages.wazuh.com/key/GPG-KEY-WAZUH | gpg --dearmor --yes -o "$cle" || { echo "ARRET : cle non telechargee"; exit 1; }
chmod 644 "$cle"
echo "deb [signed-by=$cle] https://packages.wazuh.com/4.x/apt/ stable main" > /etc/apt/sources.list.d/wazuh.list
apt-get update -qq

echo "[3/4] Installation de l'agent $version"
WAZUH_MANAGER="$serveur" WAZUH_AGENT_NAME="$nom" apt-get install -y -qq "wazuh-agent=$version" >/dev/null || { echo "ARRET : installation refusee"; exit 1; }
apt-mark hold wazuh-agent >/dev/null

conf=/var/ossec/etc/ossec.conf
if ! grep -q '/var/www' "$conf"; then
cat >> "$conf" <<'XML'

<ossec_config>
  <syscheck>
    <directories realtime="yes" report_changes="yes" check_all="yes">/var/www</directories>
  </syscheck>
  <localfile>
    <log_format>apache</log_format>
    <location>/var/log/nginx/access.log</location>
  </localfile>
  <localfile>
    <log_format>apache</log_format>
    <location>/var/log/nginx/error.log</location>
  </localfile>
</ossec_config>
XML
fi

echo "[4/4] Demarrage"
systemctl daemon-reload
systemctl enable -q wazuh-agent
systemctl restart wazuh-agent
for i in $(seq 1 24); do sleep 5; grep -q "status='connected'" /var/ossec/var/run/wazuh-agentd.state 2>/dev/null && break; done
echo "Service : $(systemctl is-active wazuh-agent)"
echo "Agent $nom : $(grep '^status=' /var/ossec/var/run/wazuh-agentd.state)"
grep -c '<log_format>journald</log_format>' "$conf" | sed 's/^/Journal systeme lu : /'
echo "TERMINE"
