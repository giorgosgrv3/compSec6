### Security of Systems and Services
#### Assignment 6 : iptables/ip6tables rules

**Gravalos Georgios-Angelos, 2021030001**  
**Kerimi Rafaela-Aikaterina, 2021030007**

---

##### Explanation of our implementation:

- for **saving** to and **loading** from the files, these two operations are essentially reversed. we move the rules from the kernel to the rule files in one case,  
  and from the rule files to the kernel in the other case.

- for **list**, we list the ipv4 and v6 rules, with arguments `-L -n -v`.  
  `-L` to list the rules, `-n` to skip reverse dns resolution from IPs to hostnames (no need for that), and `-v` was used optionally, just to provide more information.

- for **reset**, we apply the default accept all behavior to the input,output,forward chains, flush rules and delete the firewalling table, as well as flush rules and delete all user-defined chains.

- for **config**, we first created the temporary files to save the resolved ipv4 and ipv6 addresses into. 
  We loop the entire config.txt line by line.
  For each line, first we check if the line is empty or a comment, so as to skip it. Then, we check if the line is already an ipv4 or ipv6 address by matching with regex, and in that case the line is saved straight into the corresponding ipv4 or ipv6 temporary files.  
  if the line is a hostname, we query DNS A or AAAA records to obtain the IP for each hostname, in the background, in parallel, and wait until all background resolutions finish. (note here that we also tried without executing in the background, and we simply admitted defeat after the first 3 minutes of waiting).  
  Once the DNS resolution is finished, we apply the rules for ipv4 and ipv6. The rules we want to enforce concern the INPUT chain for both ipv4 and ipv6, since we want to block incoming traffic from a list of ad servers.


#### Answer to the question : Why do ads persist?

When we saw ads persisted, we initially questioned the integrity of our script, so we tried to ping the IPs of the hostnames in config.txt to make sure it works.  
As expected, we could only send the first packet of bytes out, then the script would hang.  
That was because traffic can go out from our computer to the servers in the config.txt file (OUTPUT chain is accepted), but our firewall blocks any incoming traffic from them (INPUT chain).  
So the ICMP echo request went out normally, but we never got an echo reply from it to send the second packet, because it was blocked by the firewall.  
This was how we confirmed that everything was working as expected on our side.

Having said that, there's a multitude of reasons why ads may persist:

1) Ad companies can map a single domain to a pool of many different IP addresses. The IPs can rotate, change dynamically depending on our location. Blocking one of them doesn't stop the rest from sending us ads.

2) We might be blocking a specific domain, and still be getting ads from other subdomains. For example if we block myAds.com, we might still be fetching ads from cdn.myads.com, or ads1.myAds.com. Since we're not recursively blocking the entire domain, it's a possibility.

3) Some ads may come from the server that hosts the website itself. In that case, the script isn't able to differentiate them and block the ads without blocking the page.

4) Using HTTPS means encrypting the app layer data, therefore iptables cannot inspect or filter specific GET requests, so as to block the ones concerning ads.
