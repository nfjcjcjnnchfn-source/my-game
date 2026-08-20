--[[

V3.0.4 VERSION
LAST UPDATED: MAY 12, 2025
Credits To: Urban Studios - MMr_Nobody
Product Support: https://discord.gg/fkC4EJuWga
Resell is not allowed. All sales are final.

-- || YOUTUBE CHANNEL FOR TUTORIALS: https://www.youtube.com/@urban.studios/videos || --

██╗░░░██╗███████╗██╗░░██╗██╗░█████╗░██╗░░░░░███████╗  ░██████╗██████╗░░█████╗░░██╗░░░░░░░██╗███╗░░██╗███████╗██████╗░
██║░░░██║██╔════╝██║░░██║██║██╔══██╗██║░░░░░██╔════╝  ██╔════╝██╔══██╗██╔══██╗░██║░░██╗░░██║████╗░██║██╔════╝██╔══██╗
╚██╗░██╔╝█████╗░░███████║██║██║░░╚═╝██║░░░░░█████╗░░  ╚█████╗░██████╔╝███████║░╚██╗████╗██╔╝██╔██╗██║█████╗░░██████╔╝
░╚████╔╝░██╔══╝░░██╔══██║██║██║░░██╗██║░░░░░██╔══╝░░  ░╚═══██╗██╔═══╝░██╔══██║░░████╔═████║░██║╚████║██╔══╝░░██╔══██╗
░░╚██╔╝░░███████╗██║░░██║██║╚█████╔╝███████╗███████╗  ██████╔╝██║░░░░░██║░░██║░░╚██╔╝░╚██╔╝░██║░╚███║███████╗██║░░██║
░░░╚═╝░░░╚══════╝╚═╝░░╚═╝╚═╝░╚════╝░╚══════╝╚══════╝  ╚═════╝░╚═╝░░░░░╚═╝░░╚═╝░░░╚═╝░░░╚═╝░░╚═╝░░╚══╝╚══════╝╚═╝░░╚═╝ V3

-- || INSTRUCTIONS || --

- IMPORTANT NOTE -
	Make sure you have downloaded 'framework.rbxm' file from Urban Studios Discord server (#framework channel) and
	inserted it into 'ReplicatedStorage'.
	Look for our yt tutorials if you require further assitance.
	Reference image: https://gyazo.com/a161859417f1fb9de60ab9676bd2b531

1. Enable HTTPs requests & API (Home > Game Settings > Security)
2. Drag the Folder 'Vehicle Spawner' inside Replicated Storage > framework > Systems
3. Open the 'Config' module script inside the 'Vehicle Spawner' folder and configure it according to your needs.
4. Inside this script, you will find 'Vehicle Spawner' and 'vehicles' fodlers.
	Drag both folders into 'Workspace'.
	4.1. Reference video for Step 4: https://gyazo.com/1984c384af67980925d6d91dc63ec6eb
5. To add vehicles, drag the vehicle model inside Vehicle Spawner > teamName (folder) > vehicles (folders)
	5.1. Reference image for Step 5: https://gyazo.com/330bc0657fbc46b555abaa9cc2706f21
	
Notes:
	You can now have multiple spawn locations for the same team, the script will automatically detect where the vehicle
	must spawn.
	
	1. You must have at least 1 team added in your game.
	
	2. All your vehicles must have 'vehConfig' module script inside
		2.1 Reference image for Note 2: https://gyazo.com/c538f3f6c9705caba72821bd4107e8ba
	
	3. If you want color to work properly, make sure the 'part, union or mesh' name is "color"
	
	4. Make sure you are using the newest chat version. You can verify this by:
		TextChatService > Properties: ChatVersion = TextChatService
		Reference Image: https://gyazo.com/3e70864992bade8b5fe368dd242c1cd4
		
	5. To add more dealers, you can duplicate the part inside dealers folder as many times as you need to
		(always making sure the part is inside 'dealers' folder) 
		
	6. To add more spawners, you can duplicate the part named 'plot' as many times as you need to
		(always making sure the part named 'plot' is inside the 'location' folder)
		
	7. To add more spawn locations for the same team, duplicate the folder named 'location', which must have parts named
		'plot', the script will automatically detect where the vehicle must spawn.
		
		Reference image for multiple dealers and spawn locations: https://gyazo.com/6c09f99a24c1a2d745af5fb206742bb7

]]

script:Destroy()