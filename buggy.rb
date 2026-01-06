class VideoUploadJob < ApplicationJob
  queue_as :default

  def perform(video_id)
    @video = Video.find(video_id)  # ❌ BUG 1: raises exception if not found

    log_info("Starting video upload for video #{@video.id}")
    update_video_status(:processing)

    upload_to_platform
  rescue => e
    # ❌ BUG 2: Swallows all exceptions silently
    log_error("Something went wrong")
  end

  private

  def upload_to_platform
    # ❌ BUG 3: platform_type not validated
    upload_to_youtube
  end

  def upload_to_youtube
    log_info("Uploading to YouTube")

    temp_file = create_temp_file

    youtube_service = YoutubeService.new
    youtube_id = youtube_service.upload_video(
      @video.title,
      nil,                     # ❌ BUG 4: description nil
      temp_file.path
    )

    handle_successful_upload(youtube_id)

    # ❌ BUG 5: temp file never cleaned up (resource leak)
  end

  def create_temp_file
    temp_file = Tempfile.new('video') # ❌ BUG 6: missing file extension
    # ❌ BUG 7: binmode missing (binary corruption risk)

    video_content = @video.video_file.download
    temp_file.write(video_content)
    # ❌ BUG 8: file not closed

    temp_file
  end

  def handle_successful_upload(youtube_id)
    # ❌ BUG 9: no transaction / partial update risk
    @video.update(
      status: :uploaded,
      platform_id: youtube_id
      # ❌ BUG 10: youtube_url missing
    )
  end

  def update_video_status(status)
    @video.status = status
    @video.save   # ❌ BUG 11: no validation error handling
  end

  def log_info(message)
    puts message   # ❌ BUG 12: Rails logger bypassed
  end

  def log_error(message)
    # ❌ BUG 13: error not logged anywhere
  end
end
