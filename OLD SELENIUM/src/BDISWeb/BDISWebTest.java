package BDISWeb;

import java.awt.Robot;
import java.awt.Toolkit;
import java.awt.datatransfer.StringSelection;
import java.awt.event.KeyEvent;
import java.io.PrintWriter;
import java.io.StringWriter;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;
import java.util.concurrent.TimeUnit;
import java.util.function.Function;

import org.apache.log4j.Logger;
import org.apache.log4j.PropertyConfigurator;
import org.openqa.selenium.By;
import org.openqa.selenium.NoSuchElementException;
import org.openqa.selenium.WebDriver;
import org.openqa.selenium.WebElement;
import org.openqa.selenium.chrome.ChromeDriver;
import org.openqa.selenium.ie.InternetExplorerDriver;
import org.openqa.selenium.support.ui.FluentWait;
import org.openqa.selenium.support.ui.Select;
import org.openqa.selenium.support.ui.Wait;

import config.PropertiesClass;

public class BDISWebTest {
	
	public static String baseUrl ;
	public static String usrPass ;
	public static String usrName ;
	public static String usrNameTxtBox ;
	public static String usrPassTxtBox ;
	public static String ctryLogin ;
	public static String loginBtn ;
	public static String webDriver ;
	public static String caShipNbr ;
	public static String usShipNbr ;
	public static String invalidUpass ;
	public static String dutyTypeVal ;
	public static String shipStart ;
	public static String shipEnd ;
	public static String manageAcctUser ;
	public static String brokerCode ;
	public static String brokName ;
	public static String ctyCode;
	
	//public static 
	
	static Logger logger = Logger.getLogger("BDISWebTest");
	
    
    static WebDriver driver;
    
	public static void main(String[] args) {
		// TODO Auto-generated method stub
		try{
		PropertiesClass.readPropertiesFile();	
		PropertyConfigurator.configure("log4j.properties");
		//System.setProperty("webdriver.ie.driver",webDriver);
		System.setProperty("webdriver.chrome.driver",webDriver);
		driver = new ChromeDriver();
		//driver = new InternetExplorerDriver();
		loginCase(ctyCode);
		docQuery(ctyCode);
		webStatus();
		packetPrint();
		DocType();
		uploadDocument();
		accountManagement();
		manipulateImg();
		driver.quit();
		} catch(Exception e) {
	    	StringWriter sw = new StringWriter();
	    	e.printStackTrace(new PrintWriter(sw));
	    	logger.info("BDIS Test Failed");
	    	logger.info("Error:" + sw.toString());
	    }
	}
	
	public static void loginCase(String ctryCode) {

	    logger.info("Chrome Open");
	    
	    driver.get(baseUrl);
	    
		    try {
		    	try{
		    	WebElement header = driver.findElement(By.xpath("/html/body/div/div[1]/div[2]/h1"));
		    	String strHeader = header.getText();
		    	
		    	if (strHeader.equals("Your connection is not private")) {
		    		driver.findElement(By.xpath("/html/body/div/div[2]/button[3]")).click();
		    		
		    		driver.findElement(By.xpath("/html/body/div/div[3]/p[2]/a")).click();;
		    	}
		    	}catch(Exception e) {
			    	StringWriter sw = new StringWriter();
			    	e.printStackTrace(new PrintWriter(sw));

			    }
		    	
			    WebElement username = driver.findElement(By.xpath(usrNameTxtBox));
			    username.sendKeys(usrName);
			    logger.info("Input Username");
			    WebElement password = driver.findElement(By.xpath(usrPassTxtBox));
			    password.sendKeys(usrPass);
			    logger.info("Input Password");
			    
				WebElement element = driver.findElement(By.xpath(ctryLogin));
				Select countryCBox = new Select(element);
				//String countryCode = countryCBox.getFirstSelectedOption().getText();
				countryCBox.selectByValue(ctryCode);
			    
			    driver.findElement(By.xpath(loginBtn)).click();
			    logger.info("Login Button Clicked");
	
		    } catch(Exception e) {
		    	StringWriter sw = new StringWriter();
		    	e.printStackTrace(new PrintWriter(sw));
		    	logger.info("Login Failed");
		    	logger.info("Error:" + sw.toString());
		    }
		    
		    //driver.quit();
		    logger.info("Login test Complete");
	}
	
	public static void docQuery(String cCode)
	{
		try {
			WebElement docQueryLink = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[1]/table/tbody/tr[2]/td/a"));
			docQueryLink.click();
			
			logger.info("Document Query: Click link");
			
			
			if (cCode.equals("CA"))
			{
				WebElement shipmentNbrBox = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table[1]/tbody/tr[6]/td[3]/input"));
				shipmentNbrBox.sendKeys(caShipNbr);
				logger.info("Document Query: Enter Shipment Number");
				
				WebElement searchBtn = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table[1]/tbody/tr[3]/td[3]/input"));
				searchBtn.click();
				
				logger.info("Document Query: Click Search Button");
				
				WebElement shipmentNbrResult = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/table/tbody/tr[2]/td[2]/span"));
				
				logger.info("Document Query: Check Search Result");
				if (shipmentNbrResult.getText().equals(caShipNbr))
				{
					viewImage("CA");
					}
				else
				{
					logger.info("Document Query: Failed Test");
				}
	
			}
			else
			{
				WebElement shipmentNbrBox = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table[1]/tbody/tr[6]/td[3]/input"));
				shipmentNbrBox.sendKeys(usShipNbr);
				logger.info("Document Query: Enter Shipment Number");
				
				WebElement searchBtn = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table[1]/tbody/tr[3]/td[3]/input"));
				searchBtn.click();
				
				logger.info("Document Query: Click Search Button");
				
				WebElement shipmentNbrResult = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/table/tbody/tr[2]/td[2]/span"));
				
				logger.info("Document Query: Check Search Result");
				if (shipmentNbrResult.getText().equals(usShipNbr))
				{
					viewImage("US");
					}
				else
				{
					logger.info("Document Query: Failed Test");
				}
	
			}
		}
		catch(Exception e) {
	    	StringWriter sw = new StringWriter();
	    	e.printStackTrace(new PrintWriter(sw));
	    	logger.info("Document Query: Test Failed");
	    	logger.info("Error:" + sw.toString());
	    }
		
	}
	
	public static void viewImage(String cntry) {

		try {
			//WebElement docType = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/table/tbody/tr[2]/td[4]/a"));
			//docType.click();
			
			if ( !driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/table/tbody/tr[2]/td[1]/span/input")).isSelected() )
			{
			     driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/table/tbody/tr[2]/td[1]/span/input")).click();
			}
			
			//if (cntry.equals("US"))
			//{
			//	WebElement viewPrint = driver.findElement(By.xpath("/html/body/table[2]/tbody/tr/td[2]/form/table/tbody/tr/td/table/tbody/tr[3]/td/table[2]/tbody/tr[3]/td/table/tbody/tr[2]/td/table/tbody/tr[2]/td[4]/a"));
			//	viewPrint.click();
			//}
			//else
			//{
			//	WebElement viewPrint = driver.findElement(By.xpath("/html/body/table[2]/tbody/tr/td[2]/form/table/tbody/tr/td/table/tbody/tr[3]/td/table[2]/tbody/tr[3]/td/table/tbody/tr[2]/td/table/tbody/tr[2]/td[5]/a"));
			//	viewPrint.click();
			//}
			
			//driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/table/tbody/tr[5]/td/input[1]")).click();
			driver.findElement(By.id("MainContent_btnPrint")).click();
			
			
			Set<String> handles = driver.getWindowHandles();
			List<String> ls = new ArrayList<String>(handles);
			
			String parentWindowId = ls.get(0);
			String childWindowId = ls.get(1);
			
			System.out.println("Parent ID" + parentWindowId);
			System.out.println("Child ID" + childWindowId);
			
	
			driver.switchTo().window(parentWindowId);
			
			logger.info("Document Query: Test Complete");
		}
		catch(Exception e) {
	    	StringWriter sw = new StringWriter();
	    	e.printStackTrace(new PrintWriter(sw));
	    	logger.info("Document Query: Test Failed");
	    	logger.info("Error:" + sw.toString());
	    }

	}
	
	public static void packetPrint()
	{
		try {
			WebElement packetPrint = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[1]/table/tbody/tr[3]/td/a"));
			packetPrint.click();
			logger.info("Packet Print: Clicked");
			logger.info("Packet Print: Search");
			logger.info("Packet Print: Test Complete");
		}
		catch(Exception e) {
	    	StringWriter sw = new StringWriter();
	    	e.printStackTrace(new PrintWriter(sw));
	    	logger.info("Packet Printt: Test Failed");
	    	logger.info("Error:" + sw.toString());
	    }
		
	}
	
	public static void webStatus()
	{	
		try {
			WebElement webStat = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[1]/table/tbody/tr[6]/td/a"));
			webStat.click();
			logger.info("Web Status: Clicked");
			logger.info("Web Status: Update");
			logger.info("Web Status: Test Complete");
		}
		catch(Exception e) {
	    	StringWriter sw = new StringWriter();
	    	e.printStackTrace(new PrintWriter(sw));
	    	logger.info("Web Status: Test Failed");
	    	logger.info("Error:" + sw.toString());
	    }
	}
	
	public static void DocType() {
		try {
			WebElement docTypeLink = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[1]/table/tbody/tr[7]/td/a"));
			docTypeLink.click();
			
			logger.info("Document Type: Clicked");
			
			int Display = driver.findElements(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/div/table/tbody/tr[3]/td/table/tbody/tr[4]/td[2]/a")).size();
			
			if (Display > 0)
			{
				WebElement packageLink = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/div/table/tbody/tr[3]/td/table/tbody/tr[4]/td[2]/a"));
				packageLink.click();
			}
			else
			{
				WebElement packageLink = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/div/table/tbody/tr[3]/td/table/tbody/tr[3]/td[2]/a"));
				packageLink.click();
			}
			
			//html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/div/table/tbody/tr[3]/td/table/tbody/tr[4]/td[2]/a
			//html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/div/table/tbody/tr[3]/td/table/tbody/tr[3]/td[2]/a
			
			logger.info("Document Type: Package Clicked");
			
			//WebElement addDocType = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/div/table/tbody/tr[3]/td/table/tbody/tr[1]/td/p[2]/input"));
			//addDocType.click();
			
			//WebElement DocTypeBox = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/div/table/tbody/tr[4]/td[2]/input"));
			//DocTypeBox.sendKeys("24");
			
			//WebElement submitButton = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/div/table/tbody/tr[6]/td/input[1]"));
			//submitButton.click();
			
			//WebElement descriptionBox = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/div/table/tbody/tr[4]/td[4]/input"));
			//descriptionBox.sendKeys("Selenium Test - Delete");
			
			//WebElement submitButton2 = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/div/table/tbody/tr[6]/td/input[1]"));
			//submitButton2.click();
			
			
			WebElement pagination = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/div/table/tbody/tr[3]/td/table/tbody/tr[1]/td/p[1]/table/tbody/tr[12]/td/a[5]"));
			pagination.click();
			
			logger.info("Document Type: Pagination Clicked");
			
			///html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/div/table/tbody/tr[3]/td/table/tbody/tr[1]/td/p[1]/table/tbody/tr[5]/td[3]
					
			WebElement editLink = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/div/table/tbody/tr[3]/td/table/tbody/tr[1]/td/p[1]/table/tbody/tr[5]/td[4]/a"));
			editLink.click();
			
			logger.info("Document Type: Edit Clicked");
			
			WebElement updateLink = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td/div/table/tbody/tr[3]/td/table/tbody/tr[1]/td/p[1]/table/tbody/tr[5]/td[4]/a[1]"));
			updateLink.click();
			
			logger.info("Document Type: Update Clicked");
			
			logger.info("Document Type: Test Complete");
		}
		catch(Exception e) {
	    	StringWriter sw = new StringWriter();
	    	e.printStackTrace(new PrintWriter(sw));
	    	logger.info("Document Type: Test Failed");
	    	logger.info("Error:" + sw.toString());
	    }
	}
	
	public static void uploadDocument()
	{
		try {
			WebElement uploadDocLink = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[1]/table/tbody/tr[9]/td/a"));
			uploadDocLink.click();
			
			logger.info("Upload Document: Clicked");
			
			WebElement selectPackage = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td[2]/select"));
	
			Select selPack = new Select(selectPackage);
			//String countryCode = countryCBox.getFirstSelectedOption().getText();
			selPack.selectByValue("1");
			
			logger.info("Upload Document: Select Package");
			
			WebElement createDocButton = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[4]/td/input"));
			createDocButton.click();
			
			logger.info("Upload Document: Click Ceate Document");
			
			logger.info("Upload Document: Test Complete");
		}
		catch(Exception e) {
	    	StringWriter sw = new StringWriter();
	    	e.printStackTrace(new PrintWriter(sw));
	    	logger.info("Upload Document: Test Failed");
	    	logger.info("Error:" + sw.toString());
	    }
	}
	
	public static void accountManagement()
	{
		try {
			WebElement userAdminLink = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[1]/table/tbody/tr[5]/td/a"));
			userAdminLink.click();
			logger.info("User Admin: Clicked");
			
			WebElement selectUser = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[2]/td/div/select[1]"));
			Select selUsr = new Select(selectUser);
			//String countryCode = countryCBox.getFirstSelectedOption().getText();
			selUsr.selectByValue(usrName);
			logger.info("User Admin: Select User sirroom");
			
			WebElement userPassword = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[2]/td/div/input[6]"));
			userPassword.sendKeys(usrPass);
			
			logger.info("User Admin: Update password to Primus");
			
			WebElement updateSelUsr = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/table/tbody/tr[3]/td[1]/input[4]"));
			updateSelUsr.click();
			logger.info("User Admin: Update Selected User Clicked");
			
			logger.info("User Admin: Test Complete");
		}
		catch(Exception e) {
	    	StringWriter sw = new StringWriter();
	    	e.printStackTrace(new PrintWriter(sw));
	    	logger.info("User Admin: Test Failed");
	    	logger.info("Error:" + sw.toString());
	    }
		
	}
	public static void manipulateImg()
	{
		try {
			logger.info("Manipulate Image: Start Test");
			WebElement manipulateImgLink = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[1]/table/tbody/tr[10]/td/a"));
			manipulateImgLink.click();
			
			driver.manage().timeouts().implicitlyWait(20, TimeUnit.SECONDS);
			int Display = driver.findElements(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/div/div/table/tbody/tr[4]/td[2]/div/input")).size();
			
			//logger.info(Display);
			//uploadBtn.sendKeys("Image.tif");
			if (Display > 0)
			{
				logger.info("Manipulate Image: Click Upload Button");
				WebElement uploadBtn = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/div/div/table/tbody/tr[4]/td[2]/div/input"));
				uploadBtn.click();
				logger.info("Manipulate Image: Load Upload Window");
				//driver.manage().timeouts().implicitlyWait(2, TimeUnit.MINUTES);
				enterFilePath();
			}
			else
			{
				WebElement updateBtn = driver.findElement(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/div/div/table/tbody/tr[5]/td[2]/input"));
				updateBtn.click();
				logger.info("Manipulate Image: Click Go to Pending Work");
				WebElement uploadBtn = fluentWait(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/app-root/viewer/div[2]/div/div/div[1]/label"));
				uploadBtn.click();
				driver.manage().timeouts().implicitlyWait(2, TimeUnit.MINUTES);
				logger.info("Manipulate Image: Load Upload Window");
				enterFilePath();
			}
			//driver.switchTo().activeElement().sendKeys("C:\\Selenium\\BDISImage\\Image.tif");
			driver.manage().timeouts().implicitlyWait(2, TimeUnit.MINUTES);
			
			WebElement selAllBtn = fluentWait(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/app-root/viewer/div[2]/div/div/div[2]/button"));
			selAllBtn.click();
			logger.info("Manipulate Image: Click Select All Button");
			
			WebElement delButton = fluentWait(By.xpath("/html/body/form/div[3]/table/tbody/tr/td[2]/section/app-root/viewer/div[2]/div/jquery-viewer/div[1]/div[1]/div[3]/button"));
			delButton.click();
			logger.info("Manipulate Image: Click Delete Button");
			
			driver.switchTo().alert().accept();
			
			logger.info("Manipulate Image: Test complete");

		    
		}
		catch(Exception e) {
	    	StringWriter sw = new StringWriter();
	    	e.printStackTrace(new PrintWriter(sw));
	    	logger.info("Manipulate Image: Test Failed");
	    	logger.info("Error:" + sw.toString());
		}
	}
	
	public static void enterFilePath()
	{
		try {
			logger.info("Enter File Path: Start entering file path");
			//put path to your image in a clipboard
		    StringSelection ss = new StringSelection("C:\\Selenium\\BDISImg\\Image.tif");
		    Toolkit.getDefaultToolkit().getSystemClipboard().setContents(ss, null);
			
			Robot robot = new Robot();
			//robot.delay(250);
			logger.info("Enter file path: delay done");
			  robot.keyPress(KeyEvent.VK_ENTER); robot.keyRelease(KeyEvent.VK_ENTER);
			  robot.keyPress(KeyEvent.VK_CONTROL); robot.keyPress(KeyEvent.VK_V);
			  robot.keyRelease(KeyEvent.VK_V); robot.keyRelease(KeyEvent.VK_CONTROL);
			  logger.info("Enter File Path: Complete");
			  robot.keyPress(KeyEvent.VK_ENTER); robot.keyRelease(KeyEvent.VK_ENTER);
			 
	
		}
		catch(Exception e) {
	    	StringWriter sw = new StringWriter();
	    	e.printStackTrace(new PrintWriter(sw));
	    	logger.info("Enter Path: Test Failed");
	    	logger.info("Error:" + sw.toString());
		}
	}
	
	@SuppressWarnings("deprecation")
	public static WebElement fluentWait(final By locator) {
	    Wait<WebDriver> wait = new FluentWait<WebDriver>(driver)
	            .withTimeout(30, TimeUnit.SECONDS)
	            .pollingEvery(5, TimeUnit.SECONDS)
	            .ignoring(NoSuchElementException.class);

	    WebElement foo = wait.until(new Function<WebDriver, WebElement>() {
	        public WebElement apply(WebDriver driver) {
	            return driver.findElement(locator);
	        }
	    });

	    return  foo;
	};
	
}
