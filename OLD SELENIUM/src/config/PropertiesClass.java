package config;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
//import java.io.FileNotFoundException;
import java.io.InputStream;
import java.io.OutputStream;
import java.text.DateFormat;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Properties;

import BDISWeb.BDISWebTest;

public class PropertiesClass {
	public static void main(String[] args) {
		readPropertiesFile();
	}
	public static void readPropertiesFile() {
		Properties prop = new Properties();
		
		try {
			String filePath = new File("src/config/config.properties").getAbsolutePath();
			InputStream input = new FileInputStream(filePath);
			prop.load(input);

			BDISWebTest.baseUrl = prop.getProperty("url");
			BDISWebTest.usrName = prop.getProperty("usrName");
			BDISWebTest.usrPass = prop.getProperty("usrPass");
			BDISWebTest.usrNameTxtBox = prop.getProperty("usrNameTxtBox");
			BDISWebTest.usrPassTxtBox = prop.getProperty("usrPassTxtBox");
			BDISWebTest.ctryLogin = prop.getProperty("countryLogin");
			BDISWebTest.loginBtn = prop.getProperty("loginBtn");
			BDISWebTest.webDriver = prop.getProperty("webDriver");
			BDISWebTest.caShipNbr = prop.getProperty("caShipmentNbr") ;
			BDISWebTest.usShipNbr = prop.getProperty("usShipmentNbr");
			BDISWebTest.invalidUpass = prop.getProperty("invalidUPass");
			BDISWebTest.dutyTypeVal = prop.getProperty("dutyType");
			BDISWebTest.shipStart = prop.getProperty("shipStartDate") ;
			BDISWebTest.shipEnd = prop.getProperty("shipEndDate") ;
			BDISWebTest.manageAcctUser = prop.getProperty("mngAcctUser") ;
			BDISWebTest.brokerCode = prop.getProperty("brkrCode") ;
			BDISWebTest.brokName = prop.getProperty("newBrokName") ;
			BDISWebTest.ctyCode = prop.getProperty("countryCode");
			
			
		} catch (Exception e) {
			e.printStackTrace();
		}
	}
	
	public static void writeLog(String steps, String logs) {
		
		Properties propLog = new Properties();
		try {
			DateFormat dateFormat = new SimpleDateFormat("MM/dd/yyyy HH:mm:ss");
			Date date = new Date();
			
			String date1 = dateFormat.format(date);
			
			String filePath = new File("src/config/log.properties").getAbsolutePath();
			OutputStream output = new FileOutputStream(filePath);
			propLog.setProperty(steps, logs);
			propLog.setProperty("Time", date1);
			propLog.store(output, null);
			
		} catch(Exception e) {
			e.printStackTrace();
		}
	}
}
