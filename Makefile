CLUSTER ?= platform

.PHONY: up app test down

up:
	cd terraform && terraform init && terraform apply -auto-approve

app:
	docker build -t demo-app:local app
	kind load docker-image demo-app:local --name $(CLUSTER)
	kubectl apply -f k8s/app.yaml
	kubectl -n demo rollout restart deploy/demo-app

test:
	cd app && pip install -q -r requirements.txt && pytest

down:
	cd terraform && terraform destroy -auto-approve
