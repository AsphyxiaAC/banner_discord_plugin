#pragma semicolon 1
#pragma newdecls required
#include <sourcemod>
#include <sdktools>
#include <sdkhooks>

public Plugin myinfo = {
 name = "[L4D2] Contenido Custom",
 author = "Asphyxia",
 description = "Descarga Modelos Custom Nuvs",
 version = "2023",
 url = "https://steamcommunity.com/profiles/76561198850236577/"
};

public void OnMapStart() {

// DEAD SOUL
	PrecacheSound("amazing/carola.mp3", true);
	PrecacheSound("amazing/mariowin.mp3", true);
	AddFileToDownloadsTable("sound/amazing/carola.mp3");
	AddFileToDownloadsTable("sound/amazing/mariowin.mp3");

// AMAZING CARTEL
	PrecacheModel("models/amazing_coop/cartel/amazing_cartel.dx90.vtx", true);
	PrecacheModel("models/amazing_coop/cartel/amazing_cartel.mdl", true);
	PrecacheModel("models/amazing_coop/cartel/amazing_cartel.phy", true);
	PrecacheModel("models/amazing_coop/cartel/amazing_cartel.vvd", true);
	PrecacheModel("materials/models/amazing_coop/cartel/amazing_announceboard01.vmt", true);
	PrecacheModel("materials/models/amazing_coop/cartel/amazing_announceboard01.vtf", true);
	PrecacheModel("materials/models/amazing_coop/cartel/amazing_announceboard01_1.vmt", true);
	PrecacheModel("materials/models/amazing_coop/cartel/amazing_announceboard01_2.vmt", true);
	PrecacheModel("materials/models/amazing_coop/cartel/amazing_announceboard01_3.vmt", true);
	PrecacheModel("materials/models/amazing_coop/cartel/amazing_announceboard01_4.vmt", true);
	PrecacheModel("materials/models/amazing_coop/cartel/amazing_announceboard01_ad01en.vtf", true);
	PrecacheModel("materials/models/amazing_coop/cartel/amazing_announceboard01_ad01es.vtf", true);
	PrecacheModel("materials/models/amazing_coop/cartel/amazing_announceboard01_ad01pt.vtf", true);
	PrecacheModel("materials/models/amazing_coop/cartel/amazing_announceboard01_ad01ru.vtf", true);
	AddFileToDownloadsTable("models/amazing_coop/cartel/amazing_cartel.dx90.vtx");
	AddFileToDownloadsTable("models/amazing_coop/cartel/amazing_cartel.mdl");
	AddFileToDownloadsTable("models/amazing_coop/cartel/amazing_cartel.phy");
	AddFileToDownloadsTable("models/amazing_coop/cartel/amazing_cartel.vvd");
	AddFileToDownloadsTable("materials/models/amazing_coop/cartel/amazing_announceboard01.vmt");
	AddFileToDownloadsTable("materials/models/amazing_coop/cartel/amazing_announceboard01.vtf");
	AddFileToDownloadsTable("materials/models/amazing_coop/cartel/amazing_announceboard01_1.vmt");
	AddFileToDownloadsTable("materials/models/amazing_coop/cartel/amazing_announceboard01_2.vmt");
	AddFileToDownloadsTable("materials/models/amazing_coop/cartel/amazing_announceboard01_3.vmt");
	AddFileToDownloadsTable("materials/models/amazing_coop/cartel/amazing_announceboard01_4.vmt");
	AddFileToDownloadsTable("materials/models/amazing_coop/cartel/amazing_announceboard01_ad01en.vtf");
	AddFileToDownloadsTable("materials/models/amazing_coop/cartel/amazing_announceboard01_ad01es.vtf");
	AddFileToDownloadsTable("materials/models/amazing_coop/cartel/amazing_announceboard01_ad01pt.vtf");
	AddFileToDownloadsTable("materials/models/amazing_coop/cartel/amazing_announceboard01_ad01ru.vtf");
// CALABAZAS HALLOWEN 2022 

	PrecacheModel("materials/models/gwpumpkins/gw_candle.vmt", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_candle.vtf", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_candle_nm.vtf", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_pumpkin_faces.vmt", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_pumpkin_faces.vtf", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_pumpkin_faces_nm.vmt", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_pumpkin_faces_nm.vtf", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_pumpkin_facesin.vmt", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_pumpkin_facesin.vtf", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_pumpkin_in.vmt", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_pumpkin_in.vtf", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_pumpkin_nm.vmt", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_pumpkin_nm.vtf", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_pumpkin_out.vmt", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_pumpkin_out.vtf", true);
    	PrecacheModel("materials/models/gwpumpkins/gw_pumpkin_out_nm.vtf", true);
    	PrecacheModel("models/gwpumpkins/pumpkin3.dx90.vtx", true);
    	PrecacheModel("models/gwpumpkins/pumpkin3.mdl", true);
    	PrecacheModel("models/gwpumpkins/pumpkin3.phy", true);
    	PrecacheModel("models/gwpumpkins/pumpkin3.vvd", true);
    	PrecacheModel("models/gwpumpkins/pumpkin4.dx90.vtx", true);
    	PrecacheModel("models/gwpumpkins/pumpkin4.mdl", true);
    	PrecacheModel("models/gwpumpkins/pumpkin4.phy", true);
    	PrecacheModel("models/gwpumpkins/pumpkin4.vvd", true);
    	PrecacheModel("models/gwpumpkins/pumpkin7.dx90.vtx", true);
    	PrecacheModel("models/gwpumpkins/pumpkin7.mdl", true);
    	PrecacheModel("models/gwpumpkins/pumpkin7.phy", true);
    	PrecacheModel("models/gwpumpkins/pumpkin7.vvd", true);
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_candle.vmt");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_candle.vtf");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_candle_nm.vtf");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_pumpkin_faces.vmt");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_pumpkin_faces.vtf");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_pumpkin_faces_nm.vmt");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_pumpkin_faces_nm.vtf");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_pumpkin_facesin.vmt");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_pumpkin_facesin.vtf");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_pumpkin_in.vmt");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_pumpkin_in.vtf");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_pumpkin_nm.vmt");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_pumpkin_nm.vtf");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_pumpkin_out.vmt");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_pumpkin_out.vtf");
    	AddFileToDownloadsTable("materials/models/gwpumpkins/gw_pumpkin_out_nm.vtf");
    	AddFileToDownloadsTable("models/gwpumpkins/pumpkin3.dx90.vtx");
    	AddFileToDownloadsTable("models/gwpumpkins/pumpkin3.mdl");
    	AddFileToDownloadsTable("models/gwpumpkins/pumpkin3.phy");
    	AddFileToDownloadsTable("models/gwpumpkins/pumpkin3.vvd");
    	AddFileToDownloadsTable("models/gwpumpkins/pumpkin4.dx90.vtx");
    	AddFileToDownloadsTable("models/gwpumpkins/pumpkin4.mdl");
    	AddFileToDownloadsTable("models/gwpumpkins/pumpkin4.phy");
    	AddFileToDownloadsTable("models/gwpumpkins/pumpkin4.vvd");
    	AddFileToDownloadsTable("models/gwpumpkins/pumpkin7.dx90.vtx");
 	AddFileToDownloadsTable("models/gwpumpkins/pumpkin7.mdl");
    	AddFileToDownloadsTable("models/gwpumpkins/pumpkin7.phy");
    	AddFileToDownloadsTable("models/gwpumpkins/pumpkin7.vvd");

}