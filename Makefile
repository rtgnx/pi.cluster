.PHONY: all controller worker

BUILDCTL ?= /opt/homebrew/bin/buildctl
BUILDKIT_HOST ?= unix:///Users/adrian/.lima/builder/sock/buildkitd.sock
IMAGE_SIZE ?= 1073741824
ROOT_PASSWORD ?= root
K0S_IMAGE ?= ghcr.io/k0sproject/k0s:v1.32.2-k0s.0

all: root/Dockerfile
	$(BUILDCTL) --addr $(BUILDKIT_HOST) build \
	    --frontend dockerfile.v0 \
		--local context=./root/ \
		--local dockerfile=./root/ \
		--output type=local,dest=./dist

clean:
	rm dist/*.img
