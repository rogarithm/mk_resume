require 'prawn'
require 'prawn/measurement_extensions'
require_relative 'mk_resume/font_manager'
require_relative 'mk_resume/document_writer'
require_relative 'mk_resume/layout_arranger'
require_relative 'mk_resume/formatting_config'
require_relative 'mk_resume/pdf_typesetter'

# 플레인 텍스트 형식으로 적은 이력서를 pdf로 변환하기 위한 스크립트

class ResumePrinter
  def initialize
    @layout_arranger = MkResume::LayoutArranger.new
    @font_manager = MkResume::FontManager.new
    @formatting_config = MkResume::FormattingConfig.new
    @doc_writer = MkResume::DocumentWriter.new
  end

  def print(relative_path, section_order = [
      :personal_info, :introduction, :portfolio,
      :work_experience, :side_project, :education
    ], output_nm = "output") # output_nm에 ./spec/t 같이 디렉토리 형식을 넣으면 해당 디렉토리에 결과 파일이 생성된다

    generate_pdf(output_nm) do |typeset_opts|
      typesetter = MkResume::PdfTypesetter.new
      sections = @doc_writer.read_sections(relative_path)
      section_order.each { |section_nm|
        typesetter.handler(sections[section_nm]).call(
          section_nm,
          sections[section_nm],
          typeset_opts
        )
      }
    end
  end

  # 마크다운 소스 파일 하나로 pdf를 만든다. 섹션 제목은 파일 안의 헤딩이 맡는다
  def print_file(path, output_nm)
    abort "소스 파일 없음: #{path}" unless File.file?(path)

    src = File.read(path)
    strategy = MkResume::MarkdownTypesetStrategy.new
    unless strategy.can_handle?(src)
      raise ArgumentError, "첫 줄이 markdown 마커가 아님: #{path}"
    end

    generate_pdf(output_nm) do |typeset_opts|
      strategy.render_document(strategy.strip_marker(src), typeset_opts, title: nil)
    end
  end

  private

  def generate_pdf(output_nm)
    Prawn::Document.generate(
      "#{output_nm}.pdf",
      page_size: "A4",
      margin: @layout_arranger.doc_margins
    ) do |doc|
      @font_manager.load_font(doc)

      yield({
        :doc_writer => @doc_writer,
        :doc => doc,
        :formatting_config => @formatting_config,
        :layout_arranger => @layout_arranger
      })
    end
  end
end
