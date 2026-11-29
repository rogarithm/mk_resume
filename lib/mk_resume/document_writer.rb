module MkResume
  class DocumentWriter
    attr_reader :sections

    def initialize
      @sections = {}
    end

    def read_sections(relative_path)
      Dir.entries(File.join(File.dirname(__FILE__), *relative_path))
         .reject {|entry| entry.match?(/^\..*$/)} # 반환값 중 필요 없는 ., .., .DS_Store 를 제외한다
         .map {|entry| entry.to_sym}
         .each {|file_sym| @sections.store(file_sym, read_file(file_sym.to_s, relative_path))}

      @sections
    end

    def read_file file_nm, relative_path
      File.read(File.join(File.dirname(__FILE__), *relative_path, *%W[#{file_nm}]))
    end

    def write_heading(pdf_doc, heading_sym, options = {})
      h_rule(pdf_doc)
      line_spacing(pdf_doc, 9.5)
      write_text(
        pdf_doc,
        capitalize(heading_sym),
        options
      )
    end

    def capitalize(section_title_sym)
      section_title = section_title_sym.to_s

      if section_title.match?(/.*_.*/) == false
        section_title.capitalize
      end

      section_title.split("_").map(&:capitalize).join(" ")
    end

    def draw_horizontal_rule(pdf_doc)
      pdf_doc.stroke_horizontal_rule
    end

    alias_method :h_rule, :draw_horizontal_rule

    def write_indented_text(pdf_doc, width2indent, txt, options = {})
      indent(pdf_doc, width2indent) do
        write_text(pdf_doc, txt, options)
      end
    end

    def find_txt_type(text)
      txt_type = {
        :simple_text => false,
        :only_link => false,
        :text_link_combined => false
      }
      link_regex = /\[([^\]]+)\]\(([^)]+)\)/

      # scan을 사용해서 모든 링크 매칭 확인
      matches = text.scan(link_regex)

      if matches.empty?
        txt_type[:simple_text] = true
        return txt_type
      end

      # 모든 링크를 제거한 텍스트가 비어있으면 링크만 있는 것
      text_without_links = text.gsub(link_regex, '')
      txt_type[:only_link] = true if text_without_links.strip.empty?
      txt_type[:text_link_combined] = true if !text_without_links.strip.empty?
      txt_type
    end

    # Prawn에 넘기지 않고 여기서 처리하는 스타일 전용 키
    LAYOUT_KEYS = %i[bullet indent_pt space_before rule_above line_spacing_pt].freeze
    RULE_GAP_PT = 6

    def split_style(style)
      style ||= {}
      [style.reject { |k, _| LAYOUT_KEYS.include?(k) }, style.slice(*LAYOUT_KEYS)]
    end

    def write_text(pdf_doc, txt, options = {})
      prawn_opts, layout = split_style(options)
      space_before(pdf_doc, layout)
      draw_text(pdf_doc, txt, prawn_opts)
      line_spacing(pdf_doc, layout[:line_spacing_pt] || 0)
    end

    # 불릿은 float로 그리고, 본문은 불릿 폭만큼 들여 써서 줄바꿈된 줄이 본문 첫 글자에 맞게 한다
    def write_list_item(pdf_doc, bullet, txt, style = {})
      prawn_opts, layout = split_style(style)
      space_before(pdf_doc, layout)

      pdf_doc.indent(layout[:indent_pt] || 0) do
        if bullet.nil? || bullet.empty?
          draw_text(pdf_doc, txt, prawn_opts)
        else
          pdf_doc.float { pdf_doc.text(bullet, prawn_opts) }
          bullet_width = pdf_doc.width_of(bullet + " ", prawn_opts.slice(:size, :style))
          pdf_doc.indent(bullet_width) do
            draw_text(pdf_doc, txt, prawn_opts)
          end
        end
      end

      line_spacing(pdf_doc, layout[:line_spacing_pt] || 0)
    end

    def draw_text(pdf_doc, txt, options = {})
      txt_type = find_txt_type(txt)
      if txt_type[:simple_text]
        pdf_doc.text(txt, options)
      else
        # 링크만 있는 경우도 formatted_text로 그려야 마크업이 그대로 찍히지 않고 클릭 가능한 링크가 된다
        write_formatted_text(
          pdf_doc,
          wrap_link_n_txt(txt),
          options
        )
      end
    end

    # space_before, rule_above를 처리한다. 페이지 맨 위에서는 위쪽 간격을 두지 않는다
    def space_before(pdf_doc, layout)
      return unless layout[:space_before] || layout[:rule_above]

      at_top = pdf_doc.cursor >= pdf_doc.bounds.top
      line_spacing(pdf_doc, layout[:space_before]) if layout[:space_before] && !at_top
      if layout[:rule_above]
        draw_horizontal_rule(pdf_doc)
        line_spacing(pdf_doc, RULE_GAP_PT)
      end
    end

    def line_spacing(pdf_doc, point)
      pdf_doc.move_down point
    end

    def wrap_link text
      link_style = "<color rgb='888888'><u>%s</u></color>"
      link_regex = /\[([^\]]+)\]\(([^)]+)\)/

      text.match(link_regex) ? link_style % text : text
    end

    def wrap_link_n_txt txt
      result = []
      link_regex = /\[([^\]]+)\]\(([^)]+)\)/
      remaining_text = txt

      # 텍스트를 순회하면서 모든 링크를 찾아 처리
      while match = remaining_text.match(link_regex)
        # 링크 앞의 텍스트가 있으면 추가
        before_text = match.pre_match
        if !before_text.empty?
          result << { text: before_text, leading: 6 }
        end

        # 링크 추가
        result << {
          text: match[1],  # 링크 텍스트
          leading: 6,
          styles: [:underline],
          color: "888888",
          link: match[2]  # 링크 URL
        }

        # 나머지 텍스트로 계속 진행
        remaining_text = match.post_match
      end

      # 마지막 링크 이후의 텍스트가 있으면 추가
      if !remaining_text.empty?
        result << { text: remaining_text, leading: 6 }
      end

      result
    end

    def indent(pdf_doc, left_width, &text_writer)
      val2indent = pdf_doc.width_of(left_width)
      pdf_doc.indent(val2indent, &text_writer)
    end

    def write_text_box(pdf_doc, txt, options = {})
      pdf_doc.text_box(txt, options)
    end

    def write_formatted_text(pdf_doc, texts, options = {})
      pdf_doc.formatted_text(texts, options)
    end
  end
end
