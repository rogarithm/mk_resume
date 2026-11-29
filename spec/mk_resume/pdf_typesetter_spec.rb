require_relative '../../lib/mk_resume/pdf_typesetter'
require_relative '../../lib/mk_resume/formatting_config'

describe MkResume::PdfTypesetter do
  RSpec.configure do |config|
    config.filter_run_when_matching(focus: true)
    config.example_status_persistence_file_path = 'spec/pass_fail_history'
  end

  SECTION_DATA_DIR = File.join(File.dirname(__FILE__), *%w[.. data src])
  it "요청할 전략 객체 목록을 가져올 수 있다" do
    typesetter = MkResume::PdfTypesetter.new

    typesetter.strategy_list.each {|strategy|
      expect(strategy).to match(/MkResume::.*TypesetStrategy/)
    }
  end

  it "주어진 섹션 플레인 텍스트를 처리할 수 있는 전략 객체를 검색할 수 있다" do
    typesetter = MkResume::PdfTypesetter.new

    %w[work_experience portfolio side_project introduction education personal_info].each do |section|
      src_path = File.join(SECTION_DATA_DIR, *%W[#{section}])

      expect(typesetter.find_strategy(File.read(src_path))).to eq(MkResume::MarkdownTypesetStrategy.name)
    end
  end

  it "일치하는 전략 객체가 두 개 이상일 경우 예외 처리한다" do
    typesetter = MkResume::PdfTypesetter.new

    expect {
      typesetter.validate_search_result(["MarkdownTypesetStrategy", "AnotherTypesetStrategy"])
    }.to raise_error(MkResume::TypesetStrategyFindError)
  end

  it "주어진 섹션 플레인 텍스트를 조판할 수 있는 방법을 알 수 있다" do
    typesetter = MkResume::PdfTypesetter.new

    %w[work_experience portfolio side_project introduction education personal_info].each do |section|
      src_path = File.join(SECTION_DATA_DIR, *%W[#{section}])

      expect(typesetter.handler(File.read(src_path)).lambda?).to eq(true)
    end
  end

  context "리스트 깊이를 계산한다" do
    class RecordingWriter
      attr_reader :items

      def initialize
        @items = []
      end

      def write_list_item(_doc, bullet, txt, style)
        @items << [txt, style[:bullet], style[:indent_pt]]
      end

      def write_text(*); end
    end

    class NoopArranger
      def v_space(*); end
    end

    def list_items_of(src)
      writer = RecordingWriter.new
      opts = {
        doc_writer: writer,
        doc: nil,
        formatting_config: MkResume::FormattingConfig.new,
        layout_arranger: NoopArranger.new
      }
      MkResume::MarkdownTypesetStrategy.new.render_document(src, opts, title: nil)
      writer.items
    end

    it "소스의 공백 수와 상관없이 같은 깊이를 준다" do
      two_spaces = "## 제목\n- a\n  - b\n    - c\n- d"
      four_spaces = "## 제목\n- a\n    - b\n           - c\n- d"
      one_space = "## 제목\n - a\n  - b\n   - c\n - d"

      expected = [["a", "•", 0], ["b", "–", 10], ["c", "·", 20], ["d", "•", 0]]
      expect(list_items_of(two_spaces)).to eq(expected)
      expect(list_items_of(four_spaces)).to eq(expected)
      expect(list_items_of(one_space)).to eq(expected)
    end

    it "헤딩의 자식인 리스트는 깊이 0부터 센다" do
      src = "### 제목\n  - a\n    - b"
      expect(list_items_of(src)).to eq([["a", "•", 0], ["b", "–", 10]])
    end
  end
end
