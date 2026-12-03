+++
title = 'No NAT November 2: Year of the IPv6-only network'
date = 2026-11-30T14:00:00Z
draft = false
summary = "It's been two years since my last post trying to live without IPv4. Are we ready yet?"
tags = ['ipv6', 'networking']
+++

It's been two years today since my original [No NAT November](/posts/2024-12-01-no-nat-november) post, where tried to live with IPv4 disabled on my home network for a month.

In the post I concluded that sadly there was probably still too many services on the internet which are IPv4-only holdouts for an IPv6-only network to make sense for most people. And that there was still an annoying amount of software out there that made the assumption that IPv4 connectivity was available.

I also mentioned the option of implementing NAT64 as a transition technology, allowing devices to operate in IPv6-only mode while still providing access to IPv4-only services that exist outside the network through a NAT64 gateway. This works very well for clients which ship a CLAT (client translation layer) that is aware of NAT64 and capable of translating IPv4 packets to IPv6 before they leave the device. At the time I wrote the previous post it was really only Apple who had a competent CLAT implementation.

Finally, I concluded that the best-of-both worlds solution for most people was probably to deploy IPv6-_mostly_, where we keep the network dual-stack but signal to clients that they should switch into IPv6-only mode if they're capable of doing so (i.e. if they ship a CLAT as mentioned above).

After 2 years I figured it was time to try again and see what might have changed. For another month, I disabled my dual stack IPv6-mostly network and returned it to an IPv6-only config. No IPv4 stack at all. No v4 gateway. No DHCP.

## Why? -- a recap
I wrote my original post fairly quickly since it was a dumb idea based on a meme tweet and I didn't think it would get as much attention as it did. In retrospect, I think I could have done a better job explaining _why_ I consider it a goal to deprecate IPv4 connectivity in my networks.

In short:
* IPv6 has many benefits over IPv4.
* Dual-stack (running both v4 and v6) is twice the effort/considerations/code. It gives us twice the space for misconfiguration, issues, and vulnerabilities.
* So single-stack is the goal. But if we're going to do single-stack it should be with the modern protocol with all the benefits -- so IPv6.
* And the only way we'll get to a single-stack IPv6 future is by trying this kind of IPv6-only migration and putting pressure on vendors to support this kind of config.

So, what's changed in the past two years?

## The usual suspects are still at it
I think my last post served partially as a hall-of-shame for some common services that still haven't managed to figure out IPv6 somehow. Unfortunately I really haven't seen much progress in that realm.

Still a really disappointing IPv4-only show from:
* Bluesky
* Discord
* GitHub
* Reddit
* Steam

The GitHub one is especially egregious. It's now quite common to be able to buy discounted VPS hosting without IPv4 addressing, but the fact you can't reach GitHub at all on a system like this (including GHCR, the container registry) is a really weak effort for 2026. GitLab and Codeberg have full IPv6 support, for what it's worth though.

## CLAT support is much, much better
One of my main wishlist items from the previous post was for better CLAT support across the OS spectrum. Over the past two years, I think that wish has been granted.

Adding a tightly-integrated CLAT to an OS is the magic that allows us to use an IPv6-mostly or IPv6-only network (with a NAT64 gateway) while still being able to access v4 resources such as those in the Hall of Shame above.

Previously Apple were the golden child here -- with full CLAT support across their entire product stack even devices like the AppleTV and HomePod speakers are very happy operating on a network without IPv4 connectivity. So all my Apple devices 'just worked' in IPv6-only mode, just as they did 2 years ago.

But in the time since the previous post, both Microsoft and NetworkManager have _also_ added native CLAT support, and in my testing both work very well.

On Windows, you still need to enable the CLAT after installation with:
```powershell
netsh.exe interface clat set global permit=enabled
```

![Screenshot of a Windows Terminal showing a functioning CLAT](winclat.png)

I'm very glad to see the CLAT finally land in Windows and in my testing it works fairly well but I think it's a bit of an over-cautious move from Microsoft to require a command to enable the feature. The CLAT only needs to start on networks which are actively sending DHCP Option 108 and PREF64 (or PREF64 with no IPv4 at all) so it'd probably be safe to default to `enabled` already, but I can understand their caution. It just meant that unfortunately I couldn't _install_ Windows on my IPv6-_only_ network yet as the CLAT isn't enabled during the installer/OOBE.

**Update:** In the first draft of this post I noted that the CLAT worked as expected for WSL guests but some further investigation suggests that it might have been DNS64 doing the heavy lifting there. When the WSL network is configured in `mirrored` mode, it does share the host's IPv6 connectivity properly but the IPv4 network stack does not yet seem to inherit the CLAT interface address so connections to IPv4 literals still time out within a WSL VM unfortunately. This is probably a good reason for Microsoft's caution in enabling CLAT by default.

In NetworkManager land the CLAT also works very well. It's built as an eBPF program loaded by NetworkManager on networks that send PREF64/Op108 or PREF64 without IPv4 connectivity. The CLAT was landed in NetworkManager 1.58 which means that an out-of-the-box Fedora 45 install is fully capable of setting up a CLAT on a v6-only/mostly network (even including the installer). I had no issues running and using my Fedora 45 system on my v6-only network.

With the CLAT on Fedora, Podman containers work just fine, regular applications work just fine. I did find QEMU VMs using some of the default networking options were a bit hit or miss as QEMU's default NAT only sets up IPv4 connectivity for a guest. For anyone struggling with this I'd recommend looking into [passt](https://passt.top) to provide QEMU VM networking, which is probably already installed if you're using Podman.

Fedora 45 shipping a native CLAT has an interesting-side effect too. In my previous post I complained that my Steam Deck stopped working when I tried using it on an IPv6-only network. But since I'm running Bazzite on my Steam Deck, which is downstream of Fedora 45, it gains the NetworkManager CLAT automatically. So out-of-the-box with zero config I was finally able to enjoy IPv6-only couch gaming:

![Photo of a PS4 controller held up against my TV, showing IPv4 set up to use CLAT alongside functioning IPv6](steamclat.jpg)

I did find that Steam itself was still a bit confused about connecting to an IPv6-only network directly from the Steam Big Picture UI, but this was easily solved by dropping into desktop mode and connecting there. Once connected, the settings are stored by NetworkManager and Steam is completely fine connecting from that point onwards.

Some quick searching suggests SteamOS also uses NetworkManager so I have hope that, once they're also shipping 1.58, this will mean automatic CLAT support also for those that have Valve devices they haven't flashed to run Bazzite.

## Apple may not be the golden child much longer
I've been very positive about Apple's approach to supporting CLAT and IPv6-only networks in both of these posts. And it's well-deserved. They put in a lot of work to make the experience seamless and all of my Apple devices have been running without IPv4 connectivity for that whole 2-year period.

There is one niche issue I didn't really address in the prior post though, which is that the YouTube app on AppleTV doesn't work when the CLAT is active and the system is hooked up to ethernet. It just displays a blank grey screen.

I don't know how to take screenshots on an Apple TV so here's an artist's rendition (no AI):

![This is actually just a 16:9 grey block](brokenyt.png)

The fact that this happens only on ethernet and not on Wi-Fi means I do actually suspect there's something to do with the CLAT involved here. I'm not the only one facing this bug either -- [there's a thread on Reddit](https://www.reddit.com/r/ipv6/comments/1vdjq32/ipv6mostly_clat_broken_on_wired_apple_devices/) where the author concludes it might be something to do with the CLAT interfering with checksums on ethernet but not Wi-Fi.

My main issue here is not really the bug but that Apple's bug reporting tooling is extremely opaque to consumers. I've reported this bug twice, once a while ago and then again with more info after I found the Reddit thread.

I do vaguely understand why a company with a userbase of billions might want to avoid having the equivalent of a free-for-all public Git Issues repo. But the complete lack of transparency means I have no idea whether either of my two issues ever saw human eyes, let alone whether they were escalated to the appropriate teams.

So I have no idea if this'll ever get fixed. It's been an issue for at least the 2 years I've been using the CLAT on my Apple devices. In the meantime I switched to the [Unwatched](https://apps.apple.com/us/app/unwatched-for-youtube/id6477287463) app instead which is fairly decent although limited to 1080p.

## NAT64 gateways
I'm glad I got my wish from the previous post and more systems are shipping well-supported native CLAT experiences.

But using a CLAT depends on a NAT64 gateway somewhere translating the IPv6 traffic back to IPv4 for the services which still only offer IPv4 coverage. And this means either:
* Using a [public NAT64 gateway](https://nat64.xyz/) -- where the usual caveats apply with ref to sending your traffic via untrusted third-parties.
* Hosting your own NAT64 gateway -- which can be a fair bit of work but there are guides available such as [mine for OpenBSD](/posts/2024-12-07-building-an-ipv6-focused-openbsd-home-router) and [apalrd's for OPNsense](https://www.youtube.com/watch?v=WZSdpY_VgyY).
* Your ISP hosting one for you -- although I think this is quite rare.

Here in the UK I consider myself very lucky to be able to use [Andrews & Arnold](https://www.aa.net.uk/) as an ISP, who have been [hosting NAT64 gateways](https://support.aa.net.uk/IPv6_Only#IPv6_NAT64_gateway) for customer use for many years now, meaning I don't have to bother doing it myself.

If I had a wish for this post, it would be for more ISPs to host NAT64 gateways that customers can use. When an ISP provides NAT64 support, setting up IPv6-mostly is as simple as adding the ISP's NAT64 prefix to the PREF64 option of your router advertisements, and configuring DHCP Option 108 to signal clients should switch to v6-only mode.

I'd love to see more ISPs take on this challenge, getting networks ready for users to start to opt-in to running a v6-only network on the user side.

## Conclusion: Year of the IPv6-only network
I think things have advanced a lot in the past two years. With CLAT now available in Windows and NetworkManager, I've decided that I'll be keeping my primary network IPv6-only. Once again though, I'd encourage people to experiment with at least an IPv6-_mostly_ network, especially if you have an ISP who will handle the NAT64 translation for you.

But improved CLAT support is a bit of a double-edged sword. It brings us to a really nice transitional state where it's now very possible to run v6-only networks. But it is supposed to be a _transition_ technology and I can't help but feel it might be letting some big players off the hook who really ought to have their act together by now... _\*cough\*_ GitHub.

We've seen some really great progress in 2 years and I did get my CLAT wish, but I'm a bit disappointed we haven't seen the same progress with the services still using legacy IPv4.

One last plea for devs reading this -- when FOSDEM switch their primary SSID to IPv6-_only_ next year (without even NAT64!) and all your projects break, please take the opportunity to bug GitHub about it, rather than immediately switching to the dual-stack SSID:

![Slide from FOSDEM26 indicating the intent to switch to v6-only without NAT64 for FOSDEM27](fosdemv6.jpg)

See you again in 2 years :)

-- Sent from my IPv6-only network
