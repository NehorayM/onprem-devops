d=/sys/class/dmi/id
echo "host=$(hostname) os=$(. /etc/os-release; echo $PRETTY_NAME) kernel=$(uname -r) up=$(uptime -p) date=$(date -u +%FT%TZ)"
echo "model=$(cat $d/sys_vendor) $(cat $d/product_name) bios=$(cat $d/bios_version) $(cat $d/bios_date) board=$(cat $d/board_name)"
[ -d /sys/firmware/efi ] && echo boot=UEFI || echo boot=BIOS
lscpu | grep -E 'Model name|^CPU\(s\)|Thread|Core|Socket|max MHz|Virtualization|L3'
echo "kvm=$(ls /dev/kvm 2>&1) avx=$(grep -o -w -E 'avx|avx2|sse4_2|aes' /proc/cpuinfo | sort -u | tr '\n' ' ')"
free -h | head -3; swapon --show
lsblk -o NAME,SIZE,TYPE,TRAN,ROTA,FSTYPE,MOUNTPOINTS,MODEL
df -h / | tail -1
lspci 2>/dev/null | grep -iE 'ethernet|vga|3d|display|raid|sata|nvme|non-volatile'
for i in /sys/class/net/*; do n=$(basename $i); [ $n = lo ] || echo "nic=$n mac=$(cat $i/address) speed=$(cat $i/speed 2>/dev/null) state=$(cat $i/operstate)"; done
ip -br -4 addr | grep -v '^lo'
echo "temps=$(cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | tr '\n' ' ')"
