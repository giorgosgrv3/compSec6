#!/bin/bash
# You are NOT allowed to change the files' names!
config="config.txt"
rulesV4="rulesV4"
rulesV6="rulesV6"

function firewall() {
    if [ "$EUID" -ne 0 ];then
        printf "Please run as root.\n"
        exit 1
    fi

### CONFIG ###

    if [ "$1" = "-config" ]; then
    
        if [ ! -f $config ]; then
        printf "couldn't locate the config file, exiting.\n"
        exit
        fi

        printf "..... reading config file .....\n\n"
        sleep 0.5
        printf "what'd you ask for from santa this year?\n"
        sleep 0.5
        printf "i've heard he might not exist..\n"
        sleep 0.5
        printf "why is nobody creeped out that he watches us when we sleep..??\n\n"
        sleep 0.5
        printf "anyways, this shouldn't take more than 10 seconds ..\n\n"

        # files to store resolved IPs, deleted after
        touch ipv4_temp ipv6_temp
        
        # and right here after creating the files, we declare the cleanup func called whenever the shell exits
        cleanup() {
             rm -f ipv4_temp ipv6_temp; 
            }
        trap cleanup EXIT

        # regex used to identify if a line is already an IP, therefore doesn't need DNS resolving
        re_ipv4='^([0-9]{1,3}\.){3}[0-9]{1,3}$'
        re_ipv6='^[0-9A-Fa-f:]+$'

        while IFS= read -r line; do

            line=$(echo $line | tr -d ' ')

            if [[ -z "$line" || "$line" == \#* ]]; then
                continue
            fi

            # if line is already ipv4, then skip DNS and save directly
            if echo "$line" | grep -Eq "$re_ipv4"; then
                printf "%s\n" "$line" >> ipv4_temp
                continue
            fi

            # same for ipv6
            if echo "$line" | grep -Eq "$re_ipv6" && echo "$line" | grep -q ':'; then
                printf "%s\n" "$line" >> ipv6_temp
                continue
            fi

            # if it's a name, resolve them to IPs in the background
            (
                dig +short A "$line" | grep -E '^[0-9.]+$' >> ipv4_temp
                dig +short AAAA "$line" | grep -E '^[0-9A-Fa-f:]+$' >> ipv6_temp
                #the greps are an extra check that the resolved IPs follow the strict format in order to be saved to the file,
                # cause we were getting annoying address junk from a couple domains
            ) &
        done < "$config"

        wait #until everything is resolved in the background

        # ipv4 rules
        if [ -s ipv4_temp ]; then
            sort -u ipv4_temp | while IFS= read -r line; do #sort -u to remove duplicates, some domains might map to the same IPs
                if ! iptables -C INPUT -s "$line" -j REJECT 2>/dev/null ; then #2>/dev/null cause otherwise it threw some resolution errors in console and it was annoying
                    iptables -A INPUT -s "$line" -j REJECT
                fi
            done
        fi

        #ipv6 rules
        if [ -s ipv6_temp ]; then
            sort -u ipv6_temp | while IFS= read -r line; do
                if ! ip6tables -C INPUT -s "$line" -j REJECT 2>/dev/null ; then 
                    ip6tables -A INPUT -s "$line" -j REJECT
                fi
            done
        fi

        printf "DNS resolution done, rules have been applied.\n"

### LOAD AND SAVE ###
        
    elif [ "$1" = "-save" ]; then
        iptables-save  > "$rulesV4"
        ip6tables-save > "$rulesV6"
        printf "saved all rules from kernel to files.\n"
        
    elif [ "$1" = "-load" ]; then
        iptables-restore  < "$rulesV4"
        ip6tables-restore < "$rulesV6"
        printf "loaded rules from files into kernel.\n"

### RESET AND LIST ###

#### Let's just note here that the comments below are not ai-generated. we use comments as useful educational notes for ourselves :)
        
    elif [ "$1" = "-reset"  ]; then

        #reset default accept behavior
        iptables -P INPUT ACCEPT
        iptables -P OUTPUT ACCEPT
        iptables -P FORWARD ACCEPT

        ##### v4 ##### 
        # -F (flush) rules in all chains of the table, the built-in OUTPUT,INPUT,FORWARD and all other user-defined chains exist, just empty
        # -X deletes all user-defined chains.
        iptables -F
        iptables -X 

        # also flush and delete the table with our firewalling rules. 
        # maybe the others should be flushed as well, but there were doubts in the articles we found online
        ip6tables -t filter -F
        ip6tables -t filter -X


        ###### v6 #####
        ip6tables -F
        ip6tables -X

        ip6tables -t filter -F
        ip6tables -t filter -X
   
        ip6tables -P INPUT ACCEPT
        ip6tables -P OUTPUT ACCEPT
        ip6tables -P FORWARD ACCEPT

        printf "Rules flushed and IP policies set to ACCEPT.\n"

        
    elif [ "$1" = "-list"  ]; then
        printf "\n ------- IPv4 rules --------- \n\n"
        iptables -L -n -v --line-numbers

        printf "--------- IPv6 rules ------\n\n"
        ip6tables -L -n -v --line-numbers
        
    elif [ "$1" = "-help"  ]; then
        printf "This script is responsible for creating a simple firewall mechanism. It rejects connections from specific domain names or IP addresses using iptables/ip6tables.\n\n"
        printf "Usage: $0  [OPTION]\n\n"
        printf "Options:\n\n"
        printf "  -config\t  Configure adblock rules based on the domain names and IPs of '$config' file.\n"
        printf "  -save\t\t  Save rules to '$rulesV4' and '$rulesV6'  files.\n"
        printf "  -load\t\t  Load rules from '$rulesV4' and '$rulesV6' files.\n"
        printf "  -list\t\t  List current rules for IPv4 and IPv6.\n"
        printf "  -reset\t  Reset rules to default settings (i.e. accept all).\n"
        printf "  -help\t\t  Display this help and exit.\n"
        exit 0
    else
        printf "Wrong argument. Exiting...\n"
        exit 1
    fi
}

firewall $1
exit 0