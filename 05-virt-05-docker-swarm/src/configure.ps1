$ErrorActionPreference='Stop'
$nodes=$env:NODES | ConvertFrom-Json -AsHashtable
$d=$env:LAB_DIR
if(!$d -or !(Test-Path "$d/id") -or $nodes.Count -ne 3){throw "Missing inputs"}
$nodes | ConvertTo-Json | Set-Content "$d/$env:PHASE-nodes.json" -Encoding utf8NoBOM
$opts=@('-i',"$d/id",'-o','BatchMode=yes','-o','ServerAliveInterval=10','-o','ServerAliveCountMax=6','-o','IdentitiesOnly=yes','-o','ConnectTimeout=6','-o','StrictHostKeyChecking=accept-new','-o',"UserKnownHostsFile=$d/$env:PHASE-hosts")
function Invoke-NodeCommand($name,$command) {
  & ssh.exe @opts "ubuntu@$($nodes[$name].public_ip)" $command
  if($LASTEXITCODE){throw "SSH failed on $name"}
}
function Copy-NodeFile($name,$files) {
  & scp.exe @opts @files "ubuntu@$($nodes[$name].public_ip):"
  if($LASTEXITCODE){throw "Copy failed on $name"}
}
$hosts=@()
foreach ($n in $nodes.Keys) {
  for($i=0;$i -lt 24;$i++) {
    & ssh.exe @opts "ubuntu@$($nodes[$n].public_ip)" 'true' 2>$null
    if(!$LASTEXITCODE){break}
    Start-Sleep 4
  }
  $pub=Invoke-NodeCommand $n 'cat /etc/ssh/ssh_host_ed25519_key.pub'
  $hosts+="$($nodes[$n].ansible_host) $pub"
  Invoke-NodeCommand $n 'sudo shutdown -h +45 && (cloud-init status --wait || test $? = 2)'
}
$manager='manager'
Invoke-NodeCommand $manager 'test -f ~/.ssh/id_ed25519 || ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/id_ed25519'
$pub=Invoke-NodeCommand $manager 'cat ~/.ssh/id_ed25519.pub'
if($pub -notmatch '^ssh-ed25519 [a-zA-Z0-9+/=]+ '){throw 'bad public key'}
foreach($n in 'worker1','worker2'){
  Invoke-NodeCommand $n "grep -qF '$pub' ~/.ssh/authorized_keys || echo '$pub' >> ~/.ssh/authorized_keys"
}
[IO.File]::WriteAllText("$d/hosts.lab",($hosts -join "`n")+"`n")
$vars=@{all=@{hosts=@{manager=@{ansible_connection='local';private_ip=$nodes.manager.ansible_host}};children=@{workers=@{hosts=@{worker1=@{ansible_host=$nodes.worker1.ansible_host};worker2=@{ansible_host=$nodes.worker2.ansible_host}}}}}}
$vars|ConvertTo-Json -Depth 10 | Set-Content "$d/inventory.yml" -Encoding utf8NoBOM
Copy-NodeFile $manager @("$d/hosts.lab","$d/inventory.yml","swarm.sh","app.yml","monitor.yml","site.yml","prometheus.yml","datasource.yml","dashboard.json","dashboards.yml")
Invoke-NodeCommand $manager 'install -m 600 hosts.lab ~/.ssh/known_hosts'
$ips=($nodes.manager.ansible_host,$nodes.worker1.ansible_host,$nodes.worker2.ansible_host) -join ' '
Invoke-NodeCommand $manager "bash swarm.sh $env:PHASE $ips"
