require "selenium-webdriver"
require "uri"
require "net/http"
require "rubygems"

class SongAutomationService
  def initialize
    system("clear")
    options = Selenium::WebDriver::Chrome::Options.new
    options.add_argument("--headless") # Run without UI (optional)
    @driver = Selenium::WebDriver.for :chrome, options: options
    #Set ChromeDriver options with Opera binary
    # options = Selenium::WebDriver::Chrome::Options.new
    # options.binary = "/usr/bin/opera" # Update this if your path is different
    # options.add_argument("--headless") # Run without UI (optional)

    # @driver = Selenium::WebDriver.for :chrome, options: options
  end

  def download_songs
    # REPLACE URL https://downloads.khinsider.com
    web_url = "https://downloads.khinsider.com/game-soundtracks/album/octopath-traveler-switch-switch-2-gamerip-2018"

    @driver.navigate.to(web_url)

    # Get the number of songs (avoids stale elements by using a loop index)
    total_songs = @driver.find_elements(css: "td.playlistDownloadSong").size
    puts ">>>>>>>>>>>>>>>>>> TOTAL SONGS #{total_songs} \n"

    total_songs.times do |index|
      # Consult origin page @driver and set element to download
      download_cells = @driver.find_elements(css: "td.playlistDownloadSong")

      break if index >= download_cells.size # Safety check

      # Save url to redirect
      redirect_link = download_cells[index].find_element(css: "a").attribute("href")
      puts "=============== REDIRECT: #{redirect_link}"
      # Navigate to the song's download page
      @driver.navigate.to(URI.join(web_url, redirect_link))

      wait_for_page_to_load

      # Fetch the final FLAC download link
      # REPLACE .mp3 or .flac
      begin
        download_link = @driver.find_element(css: "p a[href*='.flac'], p a[href*='.flac']")
        download_url = download_link.attribute("href")

        puts "=============== URL DOWNLOAD: #{download_url}"

        folder_path = create_folder(web_url)
        download_file(download_url, folder_path)
      rescue Selenium::WebDriver::Error::NoSuchElementError
        puts "No FLAC or MP3 link found for song #{index + 1}"
      end

      # Navigate back to the main page before fetching the next song
      @driver.navigate.to(web_url)
      wait_for_page_to_load
    end
  end

  def create_folder(url)
    folder_name = url.split("/album/").last.split("/").first
    folder_path = Rails.root.join("music_downloaded", folder_name)
    FileUtils.mkdir_p(folder_path) unless Dir.exist?(folder_path)
    folder_path
  end

  def download_file(url, folder_path)
    uri = URI.parse(url.to_s)
    filename = File.basename(uri.path)
      .gsub("%20", " ")
      .gsub("%21", "!")
      .gsub("%26", "&")
      .gsub("%27", "'")
      .gsub("%28", "(")
      .gsub("%29", ")")
      .gsub("%2C", ",")
      .gsub("%5B", "[")
      .gsub("%5D", "]")
      .gsub("%E2%80%99", "'")
      .gsub("%E2%88%9E", "∞")
    puts "=============== FILE NAME: #{filename}"

    # Send HTTP GET request to fetch the file
    response = Net::HTTP.get_response(uri)

    # Save the file locally
    file_path = folder_path.join(filename)
    if response.is_a?(Net::HTTPSuccess)
      File.open(file_path, "wb") do |file|
        file.write(response.body)
      end
      puts "###############>>>>>>>>> DOWNLOADED IN: #{file_path}"
    else
      puts "!!!!!!!!! FAILED."
    end
    puts "\n\n\n"
  end

  def wait_for_page_to_load(timeout = 3)
    Selenium::WebDriver::Wait.new(timeout: timeout).until do
      @driver.execute_script("return document.readyState") == "complete"
    end
  end

  def close
    @driver.quit
  end
end

# Usage
service = SongAutomationService.new
service.download_songs
service.close
