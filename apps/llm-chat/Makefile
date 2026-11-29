# llm-chat: a chat client for language models (OpenAI-compatible APIs and Anthropic) in Python, standard library only. Targets and conventions: ../../mk/app.mk
override APP := llm-chat
VERSION ?= 0.1.0
REV     ?= 1maemo1
DEPS    := hildonlite
RUN_CMD := /usr/bin/llm-hildon
ICON_OUT := icons/64.png
include ../../mk/app.mk

# the sources are in subdirectories, which the stamps of app.mk do not look at: the build (tests) and the package are redone when they change
$(ROOT)/build/stamps/llm-chat-$(VERSION).built $(ROOT)/build/stamps/llm-chat-$(VERSION)-$(REV).packaged: $(wildcard $(ROOT)/apps/llm-chat/llmchat/*.py $(ROOT)/apps/llm-chat/tests/*.py)
