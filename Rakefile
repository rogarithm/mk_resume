require_relative './lib/mk_resume'

def dated_output_nm(prefix)
  prefix + "_" + Time.now.strftime("%Y%m%d")[2..]
end

desc "이력서(경력기술서)를 만든다. 최상위 디렉토리 바깥 src/resume 파일 하나를 소스로 쓴다"
task :resume do
  ResumePrinter.new.print_file(
    File.expand_path('../src/resume', __dir__),
    dated_output_nm("김세훈_경력기술서")
  )
end

desc "포트폴리오를 만든다. 최상위 디렉토리 바깥 src/portfolio 파일 하나를 소스로 쓴다"
task :portfolio do
  ResumePrinter.new.print_file(
    File.expand_path('../src/portfolio', __dir__),
    dated_output_nm("김세훈_포트폴리오")
  )
end

desc "이력서와 포트폴리오를 모두 만든다"
task :all => [:resume, :portfolio]

desc "샘플용 이력서를 만든다. 현재 최상위 디렉토리 하위의 src 디렉토리에 이력서 플레인 텍스트를 소스로 쓴다"
task :sample do
  ResumePrinter.new.print %W[.. .. spec data src]
end

desc "생성 결과가 달라지지 않았는지 확인한다"
task :test do
  ResumePrinter.new.print %W[.. .. spec data src]
  x = `git diff --no-index ./output.pdf spec/data/sample.pdf`
  if x.strip != ""
    puts 'generated pdf is different from base pdf!'
  else
    puts 'ok!'
  end
end

desc "비교 기준이 될 섹션 하나에 대한 pdf를 생성한다"
task :base_only do
  [
    :personal_info, :introduction, :portfolio,
    :work_experience, :side_project, :education
  ].each do |section_nm|
    ResumePrinter.new.print(
      %W[.. .. spec data src],
      [section_nm],
      "./test/base_data/sample_#{section_nm}"
    )
  end
end

desc "생성 결과가 달라지지 않았는지 확인한다"
task :test_only, [:section_nm] do |ignore, args|
  if args[:section_nm].nil?
    abort("empty section name. abort...")
  end

  section_nm = args[:section_nm].to_sym
  ResumePrinter.new.print(
    %W[.. .. spec data src],
    [section_nm],
    "temp_#{section_nm}"
  )
  x = `git diff --no-index ./temp_#{section_nm}.pdf ./test/base_data/sample_#{section_nm}.pdf`
  if x.strip != ""
    puts 'generated pdf is different from base pdf!'
  else
    puts 'ok!'
  end
end
